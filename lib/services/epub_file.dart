import 'dart:convert';
import 'dart:typed_data';

import 'package:archive/archive.dart';
import 'package:path/path.dart' as p;
import 'package:xml/xml.dart';

/// One line of a book's table of contents.
class EpubEntry {
  final String title;

  /// The page it points at, named like [EpubPage.file].
  final String file;

  /// The place on that page, when it isn't the top.
  final String? anchor;
  final List<EpubEntry> children;

  const EpubEntry(this.title, this.file, this.anchor, this.children);
}

/// One page of a book, as HTML.
class EpubPage {
  final String file;
  final String html;
  const EpubPage(this.file, this.html);
}

/// What is inside an EPUB file (version 2 or 3).
///
/// Only the book's own description of itself (the .opf file) has to be there.
/// Many real books have small mistakes, such as a page that is missing or a
/// broken table of contents; those parts are skipped and the rest still opens.
///
/// The app stores places in a book as a position in its text, so the text of
/// [pages] and their order must never change for the same file.
class EpubFile {
  final String title;
  final String author;

  /// In reading order.
  final List<EpubPage> pages;
  final List<EpubEntry> contents;
  final List<String> css;

  /// The cover picture as it is in the file. Null when the book has none.
  final Uint8List? cover;

  const EpubFile._({
    required this.title,
    required this.author,
    required this.pages,
    required this.contents,
    required this.css,
    required this.cover,
  });

  /// Throws a FormatException (or an ArchiveException) when this isn't an EPUB.
  factory EpubFile.read(List<int> bytes) =>
      _Reader(ZipDecoder().decodeBytes(bytes)).read();
}

class _Item {
  final String id;
  final String file;
  final String type;
  final List<String> properties;
  const _Item(this.id, this.file, this.type, this.properties);
}

class _Reader {
  _Reader(Archive archive) {
    for (final f in archive.files) {
      if (!f.isFile) continue;
      _files.putIfAbsent(f.name, () => f);
      _anyCase.putIfAbsent(f.name.toLowerCase(), () => f);
    }
  }

  final _files = <String, ArchiveFile>{};
  final _anyCase = <String, ArchiveFile>{};

  EpubFile read() {
    final opfPath = _opfPath();
    final opfText = opfPath == null ? null : _text(opfPath);
    if (opfText == null) throw const FormatException('No .opf file');
    final package = XmlDocument.parse(opfText).rootElement;
    final metadata = _child(package, 'metadata');

    final items = <_Item>[];
    for (final e in _children(_child(package, 'manifest'), 'item')) {
      final id = e.getAttribute('id');
      final href = e.getAttribute('href');
      if (id == null || href == null || href.isEmpty) continue;
      items.add(_Item(
        id,
        _resolve(opfPath!, href),
        (e.getAttribute('media-type') ?? '').toLowerCase(),
        (e.getAttribute('properties') ?? '').split(RegExp(r'\s+')),
      ));
    }

    final html = {
      for (final i in items)
        if (i.type == 'application/xhtml+xml' || i.type == 'text/html') i.file,
    };
    final byId = {for (final i in items) i.id: i.file};
    final spine = _child(package, 'spine');
    var order = [
      for (final e in _children(spine, 'itemref'))
        ?byId[e.getAttribute('idref')],
    ];
    if (order.isEmpty) order = html.toList();

    return EpubFile._(
      title: _children(metadata, 'title').firstOrNull?.innerText ?? '',
      author:
          _children(metadata, 'creator').map((e) => e.innerText).join(', '),
      pages: [
        for (final file in order)
          if (html.contains(file))
            if (_text(file) case final text?) EpubPage(file, text),
      ],
      contents: _contents(package, items, spine?.getAttribute('toc')),
      css: [
        for (final i in items)
          if (i.type == 'text/css') ?_text(i.file),
      ],
      cover: _cover(metadata, items),
    );
  }

  // ---- files in the zip ----

  ArchiveFile? _file(String path) =>
      _files[path] ?? _anyCase[path.toLowerCase()];

  Uint8List? _bytes(String path) {
    final content = _file(path)?.content;
    return content == null ? null : Uint8List.fromList(content as List<int>);
  }

  String? _text(String path) {
    final bytes = _bytes(path);
    if (bytes == null) return null;
    if (bytes.length >= 2) {
      final bigEndian = bytes[0] == 0xFE && bytes[1] == 0xFF;
      if (bigEndian || (bytes[0] == 0xFF && bytes[1] == 0xFE)) {
        final data = ByteData.sublistView(bytes);
        return String.fromCharCodes([
          for (var i = 2; i + 1 < bytes.length; i += 2)
            data.getUint16(i, bigEndian ? Endian.big : Endian.little),
        ]);
      }
    }
    return utf8.decode(bytes, allowMalformed: true);
  }

  /// The path in the zip of a link that is written in the file [from].
  static String _resolve(String from, String link) {
    var path = link;
    try {
      path = Uri.decodeFull(link);
    } catch (_) {} // a stray % in a file name
    final joined =
        p.posix.normalize(p.posix.join(p.posix.dirname(from), path));
    return joined.startsWith('/') ? joined.substring(1) : joined;
  }

  String? _opfPath() {
    final container = _text('META-INF/container.xml');
    if (container != null) {
      try {
        final path = XmlDocument.parse(container)
            .descendantElements
            .where((e) => e.name.local == 'rootfile')
            .firstOrNull
            ?.getAttribute('full-path');
        if (path != null && _file(path) != null) return path;
      } on XmlException catch (_) {} // look for it below
    }
    return _files.keys
        .where((name) => name.toLowerCase().endsWith('.opf'))
        .firstOrNull;
  }

  // ---- the package file ----

  static Iterable<XmlElement> _children(XmlElement? parent, String name) =>
      (parent?.childElements ?? const <XmlElement>[])
          .where((e) => e.name.local.toLowerCase() == name.toLowerCase());

  static XmlElement? _child(XmlElement? parent, String name) =>
      _children(parent, name).firstOrNull;

  Uint8List? _cover(XmlElement? metadata, List<_Item> items) {
    // EPUB 3 marks the picture itself, EPUB 2 names it in the metadata
    final marked =
        items.where((i) => i.properties.contains('cover-image')).firstOrNull;
    final name = _children(metadata, 'meta')
        .where((e) => e.getAttribute('name')?.toLowerCase() == 'cover')
        .firstOrNull
        ?.getAttribute('content')
        ?.toLowerCase();
    final item = marked ??
        items
            .where((i) =>
                i.id.toLowerCase() == name && i.type.startsWith('image/'))
            .firstOrNull;
    return item == null ? null : _bytes(item.file);
  }

  // ---- table of contents ----

  /// Empty when there is none, or it is too broken to read.
  List<EpubEntry> _contents(
      XmlElement package, List<_Item> items, String? tocId) {
    final nav = items.where((i) => i.properties.contains('nav')).firstOrNull;
    final ncx = items
            .where((i) => i.id.toLowerCase() == tocId?.toLowerCase())
            .firstOrNull ??
        items.where((i) => i.type == 'application/x-dtbncx+xml').firstOrNull;

    // a book can have both: which one counts must not change (see EpubFile)
    final isV3 = (package.getAttribute('version') ?? '').startsWith('3');
    for (final item in isV3 ? [nav, ncx] : [ncx, nav]) {
      final text = item == null ? null : _text(item.file);
      if (text == null) continue;
      try {
        final root = XmlDocument.parse(text).rootElement;
        final list = item == nav ? _fromNav(root, item!.file) : _fromNcx(root, item!.file);
        if (list.isNotEmpty) return list;
      } on XmlException catch (_) {} // try the other one
    }
    return const [];
  }

  List<EpubEntry> _fromNcx(XmlElement root, String from) {
    List<EpubEntry> points(XmlElement? parent) => [
          for (final e in _children(parent, 'navPoint'))
            ..._entry(
              _child(_child(e, 'navLabel'), 'text')?.innerText,
              _child(e, 'content')?.getAttribute('src'),
              from,
              points(e),
            ),
        ];
    return points(_child(root, 'navMap'));
  }

  List<EpubEntry> _fromNav(XmlElement root, String from) {
    final navs =
        root.descendantElements.where((e) => e.name.local == 'nav').toList();
    final toc = navs
            .where((e) => e.attributes.any((a) =>
                a.name.local == 'type' &&
                a.value.split(RegExp(r'\s+')).contains('toc')))
            .firstOrNull ??
        navs.firstOrNull;
    List<EpubEntry> points(XmlElement? parent) => [
          for (final li in _children(_child(parent, 'ol'), 'li'))
            ..._entry(
              (_child(li, 'a') ?? _child(li, 'span'))?.innerText.trim(),
              _child(li, 'a')?.getAttribute('href'),
              from,
              points(li),
            ),
        ];
    return points(toc);
  }

  /// A heading without a link isn't a place to go to, so its lines move up.
  static List<EpubEntry> _entry(
      String? title, String? link, String from, List<EpubEntry> children) {
    if (link == null || link.isEmpty) return children;
    final hash = link.indexOf('#');
    final path = hash < 0 ? link : link.substring(0, hash);
    return [
      EpubEntry(
        title ?? '',
        path.isEmpty ? from : _resolve(from, path),
        hash < 0 ? null : link.substring(hash + 1),
        children,
      ),
    ];
  }
}
