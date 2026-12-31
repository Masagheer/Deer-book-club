import 'dart:typed_data';

import 'package:html/dom.dart' as dom;
import 'package:html/parser.dart' as html_parser;

import 'package:deer_bookclub_app/services/epub_file.dart';

import '../models/reader_models.dart';

/// Turns an epub file into readable text blocks (in reading order)
/// plus a contents tree whose entries point at character offsets.
class EpubParser {
  static const Set<String> _headingTags = {'h1', 'h2', 'h3', 'h4', 'h5', 'h6'};
  static const Set<String> _blockTags = {
    'p', 'div', 'section', 'article', 'blockquote', 'ul', 'ol', 'li',
    'table', 'tr', 'td', 'pre', 'aside', 'figure', 'body',
    'h1', 'h2', 'h3', 'h4', 'h5', 'h6',
  };

  Set<String> _centeredClasses = {};
  final Map<String, int> _anchors = {};
  final Map<String, int> _fileBase = {};
  String _curFile = '';
  int _curBase = 0;
  int _fileChars = 0;

  Future<ParsedBook> parse(Uint8List bytes) async {
    final book = EpubFile.read(bytes);

    // chapter titles from the table of contents, keyed by file name
    final titles = <String, String>{};
    void collect(List<EpubEntry> list) {
      for (final e in list) {
        final title = e.title.trim();
        if (title.isNotEmpty) titles.putIfAbsent(e.file, () => title);
        collect(e.children);
      }
    }

    collect(book.contents);

    // CSS classes that the book centers
    final centered = <String>{};
    for (final css in book.css) {
      final text = css.replaceAll(RegExp(r'/\*.*?\*/', dotAll: true), '');
      for (final m in RegExp(r'([^{}]+)\{([^}]*)\}').allMatches(text)) {
        if (!RegExp(r'text-align\s*:\s*center', caseSensitive: false)
            .hasMatch(m.group(2)!)) {
          continue;
        }
        for (final sel in m.group(1)!.split(',')) {
          final one =
              RegExp(r'^\s*[a-zA-Z0-9]*\.([\w-]+)\s*$').firstMatch(sel);
          if (one != null) centered.add(one.group(1)!);
        }
      }
    }
    _centeredClasses = centered;

    _anchors.clear();
    _fileBase.clear();
    final chapterStarts = <int>[];
    int running = 0; // same counting as the paginator: length + 1 per block

    final chapters = <ReaderChapter>[];
    for (final page in book.pages) {
      final body = html_parser.parse(page.html).body;
      if (body == null) continue;

      _curFile = _norm(page.file);
      _curBase = running;
      _fileChars = 0;
      _fileBase[_curFile] = running;

      final blocks = <ReaderBlock>[];
      _collectBlocks(body, blocks);
      if (blocks.isEmpty) continue; // e.g. cover page with only an image

      var title = titles[page.file] ?? '';
      if (title.isEmpty && blocks.first.heading) title = blocks.first.text;

      chapters.add(ReaderChapter(title, blocks));
      chapterStarts.add(running);
      running += _fileChars;
    }

    // the real table of contents, as a tree
    final toc = _buildToc(book.contents);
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

  // ---- table of contents helpers ----

  String _norm(String s) {
    var x = s.split('#').first;
    try {
      x = Uri.decodeFull(x);
    } catch (_) {}
    return x.split('/').last;
  }

  List<TocNode> _buildToc(List<EpubEntry> list) {
    final out = <TocNode>[];
    for (final e in list) {
      final title = e.title.trim();
      out.add(TocNode(
        title.isEmpty ? 'Untitled' : title,
        e.file,
        e.anchor,
        _buildToc(e.children),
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
      final style = (e.attributes['style'] ?? '').toLowerCase();
      if (RegExp(r'text-align\s*:\s*center').hasMatch(style)) return true;
      if ((e.attributes['align'] ?? '').toLowerCase() == 'center') return true;
      if (e.localName == 'center') return true;
      final classes = (e.attributes['class'] ?? '').split(RegExp(r'\s+'));
      if (classes.any(_centeredClasses.contains)) return true;
      e = e.parent;
    }
    return false;
  }

  void _collectBlocks(dom.Element el, List<ReaderBlock> out) {
    final tag = el.localName ?? '';
    if (tag == 'script' || tag == 'style' || tag == 'head') return;

    _recordIds(el);

    if (_headingTags.contains(tag)) {
      for (final d in el.querySelectorAll('[id]')) {
        _recordIds(d);
      }
      final t = _clean(el.text);
      if (t.isNotEmpty) _emit(out, ReaderBlock(t, heading: true));
      return;
    }

    final hasBlockChild =
        el.children.any((c) => _blockTags.contains(c.localName));

    if (hasBlockChild) {
      for (final node in el.nodes) {
        if (node is dom.Element) {
          _collectBlocks(node, out);
        } else if (node is dom.Text) {
          final t = _clean(node.text);
          if (t.isNotEmpty) {
            _emit(out, ReaderBlock(t, center: _isCentered(el)));
          }
        }
      }
    } else {
      for (final d in el.querySelectorAll('[id]')) {
        _recordIds(d);
      }
      final t = _clean(el.text);
      if (t.isNotEmpty) _emit(out, ReaderBlock(t, center: _isCentered(el)));
    }
  }

  String _clean(String s) => s.replaceAll(RegExp(r'\s+'), ' ').trim();
}