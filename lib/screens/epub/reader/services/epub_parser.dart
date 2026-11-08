import 'dart:typed_data';

import 'package:epubx/epubx.dart' show EpubReader, EpubChapter;
import 'package:flutter/foundation.dart';
import 'package:html/dom.dart' as dom;
import 'package:html/parser.dart' as html_parser;

import '../models/reader_models.dart';
import 'book_fonts.dart';

class _Seg {
  final String text;
  final RunStyle style;
  _Seg(this.text, this.style);
}

class _Flat {
  final String text;
  final List<StyleRun> runs;
  _Flat(this.text, this.runs);
}

/// Turns an epub file into readable text blocks (in reading order), each with
/// its style runs, plus a contents tree whose entries point at character
/// offsets. Also registers the fonts embedded in the book.
class EpubParser {
  static const Set<String> _headingTags = {'h1', 'h2', 'h3', 'h4', 'h5', 'h6'};
  static const Set<String> _blockTags = {
    'p', 'div', 'section', 'article', 'blockquote', 'ul', 'ol', 'li',
    'table', 'tr', 'td', 'pre', 'aside', 'figure', 'body',
    'h1', 'h2', 'h3', 'h4', 'h5', 'h6',
  };

  // CSS from the book
  final Map<String, Map<String, String>> _classRules = {};
  final Map<String, Map<String, String>> _tagRules = {};
  String? _defaultNorm; // the book's body font, compared by first name

  // contents tree bookkeeping
  final Map<String, int> _anchors = {};
  final Map<String, int> _fileBase = {};
  String _curFile = '';
  int _curBase = 0;
  int _fileChars = 0;

  Future<ParsedBook> parse(Uint8List bytes) async {
    final book = await EpubReader.readBook(bytes);

    // chapter titles from the table of contents, keyed by file name
    final titles = <String, String>{};
    void collect(List<EpubChapter>? list) {
      for (final ch in list ?? const <EpubChapter>[]) {
        final file = ch.ContentFileName;
        final title = ch.Title?.trim();
        if (file != null &&
            title != null &&
            title.isNotEmpty &&
            !titles.containsKey(file)) {
          titles[file] = title;
        }
        collect(ch.SubChapters);
      }
    }

    collect(book.Chapters);

    final htmlFiles = book.Content?.Html ?? {};

    // ---- CSS: class rules, tag rules, @font-face ----
    _classRules.clear();
    _tagRules.clear();
    _defaultNorm = null;
    BookFonts.defaultRaw = null;
    final faces = <FontFace>[];

    for (final css in (book.Content?.Css ?? {}).values) {
      final text = (css.Content ?? '')
          .replaceAll(RegExp(r'/\*.*?\*/', dotAll: true), '');
      for (final m in RegExp(r'([^{}]+)\{([^}]*)\}').allMatches(text)) {
        final selectors = m.group(1)!.trim();
        final decls = _decls(m.group(2)!);

        if (selectors.startsWith('@font-face')) {
          final fam = decls['font-family'];
          final src = decls['src'];
          if (fam == null || src == null) continue;
          final url = RegExp(r'''url\(\s*["']?([^)"']+)["']?\s*\)''')
              .firstMatch(src)
              ?.group(1);
          if (url == null) continue;
          final w = (decls['font-weight'] ?? '').toLowerCase();
          final bold = w.startsWith('bold') ||
              ((int.tryParse(w) ?? 400) >= 600);
          final italic = (decls['font-style'] ?? '').toLowerCase().contains('italic') ||
              (decls['font-style'] ?? '').toLowerCase().contains('oblique');
          faces.add(FontFace(_cleanFamily(fam), _base(url), bold, italic));
          continue;
        }
        if (selectors.startsWith('@')) continue;

        for (final sel in selectors.split(',')) {
          final cls =
              RegExp(r'^\s*([a-zA-Z0-9]*)\.([\w-]+)\s*$').firstMatch(sel);
          if (cls != null) {
            (_classRules[cls.group(2)!] ??= {}).addAll(decls);
            continue;
          }
          final tag = RegExp(r'^\s*([a-zA-Z][a-zA-Z0-9]*)\s*$').firstMatch(sel);
          if (tag != null) {
            (_tagRules[tag.group(1)!.toLowerCase()] ??= {}).addAll(decls);
          }
        }
      }
    }

    final bodyFam = _tagRules['body']?['font-family'];
    if (bodyFam != null) _setDefault(bodyFam);

    // ---- fonts shipped inside the epub ----
    final fontFiles = <String, Uint8List>{};
    void addFont(String key, dynamic file) {
      final lower = key.toLowerCase();
      if (!lower.endsWith('.ttf') && !lower.endsWith('.otf')) return;
      try {
        final data = file.Content as List<int>?;
        if (data != null && data.isNotEmpty) {
          fontFiles[_base(key)] = Uint8List.fromList(data);
        }
      } catch (_) {}
    }

    (book.Content?.Fonts ?? {}).forEach(addFont);
    (book.Content?.AllFiles ?? {}).forEach(addFont);

    debugPrint('BOOK FONT FILES: ${fontFiles.keys.toList()}');
    debugPrint(
        'BOOK FONT FACES: ${faces.map((f) => '${f.family}->${f.file}').toList()}');
    await BookFonts.load(faces, fontFiles);

    // ---- chapters ----
    final hrefById = <String, String>{};
    for (final item in book.Schema?.Package?.Manifest?.Items ?? []) {
      if (item.Id != null && item.Href != null) {
        hrefById[item.Id!] = item.Href!;
      }
    }

    // reading order comes from the spine
    final hrefs = <String>[];
    for (final ref in book.Schema?.Package?.Spine?.Items ?? []) {
      final href = hrefById[ref.IdRef];
      if (href != null) hrefs.add(href);
    }
    if (hrefs.isEmpty) hrefs.addAll(htmlFiles.keys);

    _anchors.clear();
    _fileBase.clear();
    final chapterStarts = <int>[];
    int running = 0; // same counting as the paginator: length + 1 per block

    final chapters = <ReaderChapter>[];
    for (final href in hrefs) {
      final file = htmlFiles[href] ?? htmlFiles[Uri.decodeFull(href)];
      final content = file?.Content;
      if (content == null || content.isEmpty) continue;

      final body = html_parser.parse(content).body;
      if (body == null) continue;

      if (_defaultNorm == null) {
        final ff = _decls(body.attributes['style'] ?? '')['font-family'];
        if (ff != null) _setDefault(ff);
      }

      _curFile = _norm(href);
      _curBase = running;
      _fileChars = 0;
      _fileBase[_curFile] = running;

      final blocks = <ReaderBlock>[];
      _collectBlocks(body, blocks);
      if (blocks.isEmpty) continue; // e.g. cover page with only an image

      var title = titles[href] ?? '';
      if (title.isEmpty && blocks.first.heading) title = blocks.first.text;

      chapters.add(ReaderChapter(title, blocks));
      chapterStarts.add(running);
      running += _fileChars;
    }

    // the real table of contents, as a tree
    final toc = _buildToc(book.Chapters);
    for (final n in toc) {
      _resolveToc(n);
    }
    _prune(toc);

    // books with no table of contents: fall back to a flat list
    if (toc.isEmpty) {
      for (int i = 0; i < chapters.length; i++) {
        final n = TocNode(
          chapters[i].title.isEmpty ? 'Section ${i + 1}' : chapters[i].title,
          null,
          null,
          <TocNode>[],
        );
        n.charOffset = chapterStarts[i];
        toc.add(n);
      }
    }

    return ParsedBook(chapters, toc);
  }

  // ---- CSS helpers ----

  Map<String, String> _decls(String s) {
    final m = <String, String>{};
    for (final part in s.split(';')) {
      final i = part.indexOf(':');
      if (i < 0) continue;
      m[part.substring(0, i).trim().toLowerCase()] =
          part.substring(i + 1).trim();
    }
    return m;
  }

  String _cleanFamily(String raw) => raw
      .replaceAll(RegExp(r'''["']'''), '')
      .replaceAll('!important', '')
      .trim();

  String _firstNorm(String raw) => BookFonts.norm(raw.split(',').first);

  void _setDefault(String raw) {
    final clean = _cleanFamily(raw);
    _defaultNorm = _firstNorm(clean);
    BookFonts.defaultRaw = clean;
  }

  String _base(String path) {
    var p = path.split('?').first.split('#').first;
    try {
      p = Uri.decodeFull(p);
    } catch (_) {}
    return p.split('/').last.split('\\').last.toLowerCase();
  }

  // ---- style of an element, on top of its parent's ----

  RunStyle _apply(dom.Element el, RunStyle s) {
    String? family = s.family;
    bool bold = s.bold;
    bool italic = s.italic;
    bool underline = s.underline;
    bool caps = s.smallCaps;

    void props(Map<String, String>? p) {
      if (p == null) return;

      final ff = p['font-family'];
      if (ff != null) family = _cleanFamily(ff);

      final fw = p['font-weight']?.toLowerCase();
      if (fw != null) {
        if (fw.startsWith('bold')) {
          bold = true;
        } else if (fw.startsWith('normal') || fw.startsWith('lighter')) {
          bold = false;
        } else {
          final n = int.tryParse(fw);
          if (n != null) bold = n >= 600;
        }
      }

      final fs = p['font-style']?.toLowerCase();
      if (fs != null) {
        if (fs.contains('italic') || fs.contains('oblique')) {
          italic = true;
        } else if (fs.startsWith('normal')) {
          italic = false;
        }
      }

      final td = (p['text-decoration'] ?? p['text-decoration-line'])
          ?.toLowerCase();
      if (td != null) {
        if (td.contains('underline')) {
          underline = true;
        } else if (td.contains('none')) {
          underline = false;
        }
      }

      final fv =
          (p['font-variant'] ?? p['font-variant-caps'])?.toLowerCase();
      if (fv != null) {
        if (fv.contains('small-caps')) {
          caps = true;
        } else if (fv.contains('normal')) {
          caps = false;
        }
      }
    }

    final tag = el.localName ?? '';
    switch (tag) {
      case 'em':
      case 'i':
      case 'cite':
      case 'dfn':
        italic = true;
        break;
      case 'strong':
      case 'b':
        bold = true;
        break;
      case 'u':
      case 'ins':
        underline = true;
        break;
      case 'tt':
      case 'code':
      case 'kbd':
      case 'samp':
      case 'pre':
        family = 'monospace';
        break;
    }

    props(_tagRules[tag]);
    for (final c in (el.attributes['class'] ?? '').split(RegExp(r'\s+'))) {
      if (c.isNotEmpty) props(_classRules[c]);
    }
    final inline = el.attributes['style'];
    if (inline != null && inline.isNotEmpty) props(_decls(inline));

    // the book's own body font is just "the default": it follows the
    // reader's font choice instead of overriding it
    final fam = family;
    if (fam != null && _defaultNorm != null && _firstNorm(fam) == _defaultNorm) {
      family = null;
    }

    return RunStyle(
      family: family,
      bold: bold,
      italic: italic,
      underline: underline,
      smallCaps: caps,
    );
  }

  RunStyle _chain(dom.Element el) {
    final list = <dom.Element>[];
    dom.Element? e = el;
    while (e != null) {
      list.add(e);
      e = e.parent;
    }
    var s = RunStyle.plain;
    for (final x in list.reversed) {
      s = _apply(x, s);
    }
    return s;
  }

  // ---- table of contents helpers ----

  String _norm(String s) {
    var x = s.split('#').first;
    try {
      x = Uri.decodeFull(x);
    } catch (_) {}
    return x.split('/').last;
  }

  List<TocNode> _buildToc(List<EpubChapter>? list) {
    final out = <TocNode>[];
    for (final ch in list ?? const <EpubChapter>[]) {
      final title = (ch.Title ?? '').trim();
      out.add(TocNode(
        title.isEmpty ? 'Untitled' : title,
        ch.ContentFileName,
        ch.Anchor,
        _buildToc(ch.SubChapters),
      ));
    }
    return out;
  }

  int? _resolveToc(TocNode n) {
    int? own;
    final file = n.file;
    if (file != null) {
      final f = _norm(file);
      final a = n.anchor;
      if (a != null && a.isNotEmpty) own = _anchors['$f#$a'];
      own ??= _fileBase[f];
    }
    int? firstChild;
    for (final c in n.children) {
      final r = _resolveToc(c);
      firstChild ??= r;
    }
    n.charOffset = own ?? firstChild;
    return n.charOffset;
  }

  void _prune(List<TocNode> nodes) {
    nodes.removeWhere((n) => n.charOffset == null);
    for (final n in nodes) {
      _prune(n.children);
    }
  }

  // ---- text blocks ----

  void _emit(List<ReaderBlock> out, ReaderBlock b) {
    out.add(b);
    _fileChars += b.text.length + 1;
  }

  void _recordIds(dom.Element el) {
    final id = el.attributes['id'];
    if (id != null && id.isNotEmpty) {
      _anchors.putIfAbsent('$_curFile#$id', () => _curBase + _fileChars);
    }
  }

  bool _isCentered(dom.Element el) {
    dom.Element? e = el;
    while (e != null) {
      final inline = _decls(e.attributes['style'] ?? '');
      if ((inline['text-align'] ?? '').toLowerCase().contains('center')) {
        return true;
      }
      if ((e.attributes['align'] ?? '').toLowerCase() == 'center') return true;
      if (e.localName == 'center') return true;
      for (final c in (e.attributes['class'] ?? '').split(RegExp(r'\s+'))) {
        if ((_classRules[c]?['text-align'] ?? '')
            .toLowerCase()
            .contains('center')) {
          return true;
        }
      }
      e = e.parent;
    }
    return false;
  }

  void _inline(List<dom.Node> nodes, RunStyle style, List<_Seg> out) {
    for (final n in nodes) {
      if (n is dom.Text) {
        out.add(_Seg(n.text, style));
      } else if (n is dom.Element) {
        final tag = n.localName ?? '';
        if (tag == 'script' || tag == 'style') continue;
        if (tag == 'br') {
          out.add(_Seg(' ', style));
          continue;
        }
        _inline(n.nodes, _apply(n, style), out);
      }
    }
  }

  /// Collapses whitespace like a browser and keeps the style runs in step.
  _Flat _flatten(List<_Seg> segs) {
    final sb = StringBuffer();
    final runs = <StyleRun>[];
    int len = 0;
    bool lastSpace = true; // also trims leading whitespace

    for (final seg in segs) {
      final start = len;
      final t = seg.text;
      for (int i = 0; i < t.length; i++) {
        final c = t.codeUnitAt(i);
        final ws = c == 32 || c == 10 || c == 9 || c == 13 || c == 12 || c == 0xA0;
        if (ws) {
          if (!lastSpace) {
            sb.writeCharCode(32);
            len++;
            lastSpace = true;
          }
        } else {
          sb.writeCharCode(c);
          len++;
          lastSpace = false;
        }
      }
      if (len > start) {
        if (runs.isNotEmpty &&
            runs.last.end == start &&
            runs.last.style == seg.style) {
          runs[runs.length - 1] = StyleRun(runs.last.start, len, seg.style);
        } else {
          runs.add(StyleRun(start, len, seg.style));
        }
      }
    }

    var text = sb.toString();
    if (text.endsWith(' ') && runs.isNotEmpty) {
      text = text.substring(0, text.length - 1);
      final last = runs.last;
      if (last.end - 1 <= last.start) {
        runs.removeLast();
      } else {
        runs[runs.length - 1] = StyleRun(last.start, last.end - 1, last.style);
      }
    }
    return _Flat(text, runs);
  }

  void _collectBlocks(dom.Element el, List<ReaderBlock> out) {
    final tag = el.localName ?? '';
    if (tag == 'script' || tag == 'style' || tag == 'head') return;

    _recordIds(el);

    if (_headingTags.contains(tag)) {
      for (final d in el.querySelectorAll('[id]')) {
        _recordIds(d);
      }
      final t = el.text.replaceAll(RegExp(r'\s+'), ' ').trim();
      if (t.isNotEmpty) {
        _emit(
          out,
          ReaderBlock(t,
              heading: true, runs: [StyleRun(0, t.length, RunStyle.plain)]),
        );
      }
      return;
    }

    final hasBlockChild =
        el.children.any((c) => _blockTags.contains(c.localName));

    if (hasBlockChild) {
      for (final node in el.nodes) {
        if (node is dom.Element) {
          _collectBlocks(node, out);
        } else if (node is dom.Text) {
          final f = _flatten([_Seg(node.text, _chain(el))]);
          if (f.text.isNotEmpty) {
            _emit(out,
                ReaderBlock(f.text, center: _isCentered(el), runs: f.runs));
          }
        }
      }
    } else {
      for (final d in el.querySelectorAll('[id]')) {
        _recordIds(d);
      }
      final segs = <_Seg>[];
      _inline(el.nodes, _chain(el), segs);
      final f = _flatten(segs);
      if (f.text.isNotEmpty) {
        _emit(out, ReaderBlock(f.text, center: _isCentered(el), runs: f.runs));
      }
    }
  }
}