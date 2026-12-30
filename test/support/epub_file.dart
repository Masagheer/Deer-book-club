import 'dart:convert';
import 'dart:math';
import 'dart:typed_data';

import 'package:archive/archive.dart';

/// A small but real EPUB. Every item of [chapters] is a list of paragraphs.
Uint8List epubFile(
  List<List<String>> chapters, {
  String title = 'The Quiet Deer',
  String author = 'A. Writer',
  Map<String, String> extra = const {},
}) {
  final archive = Archive();
  void add(String name, String text) {
    final data = utf8.encode(text);
    archive.addFile(ArchiveFile(name, data.length, data));
  }

  final ids = [for (var i = 0; i < chapters.length; i++) 'c$i'];
  add('mimetype', 'application/epub+zip');
  add('META-INF/container.xml', '''<?xml version="1.0"?>
<container version="1.0" xmlns="urn:oasis:names:tc:opendocument:xmlns:container">
<rootfiles><rootfile full-path="OEBPS/content.opf" media-type="application/oebps-package+xml"/></rootfiles></container>''');
  add('OEBPS/content.opf', '''<?xml version="1.0"?>
<package xmlns="http://www.idpf.org/2007/opf" unique-identifier="id" version="2.0">
<metadata xmlns:dc="http://purl.org/dc/elements/1.1/" xmlns:opf="http://www.idpf.org/2007/opf">
<dc:title>$title</dc:title><dc:creator>$author</dc:creator><dc:language>en</dc:language>
<dc:identifier id="id">x</dc:identifier></metadata>
<manifest><item id="ncx" href="toc.ncx" media-type="application/x-dtbncx+xml"/>
${[for (final i in ids) '<item id="$i" href="$i.xhtml" media-type="application/xhtml+xml"/>'].join()}</manifest>
<spine toc="ncx">${[for (final i in ids) '<itemref idref="$i"/>'].join()}</spine></package>''');
  add('OEBPS/toc.ncx', '''<?xml version="1.0"?>
<ncx xmlns="http://www.daisy.org/z3986/2005/ncx/" version="2005-1"><head><meta name="dtb:uid" content="x"/></head>
<docTitle><text>$title</text></docTitle><navMap>${[
    for (final (n, i) in ids.indexed)
      '<navPoint id="n$n" playOrder="${n + 1}"><navLabel><text>Part $n</text></navLabel><content src="$i.xhtml"/></navPoint>',
  ].join()}</navMap></ncx>''');
  for (final (n, c) in chapters.indexed) {
    add('OEBPS/c$n.xhtml',
        '<html><body>${[for (final p in c) '<p>$p</p>'].join()}</body></html>');
  }
  extra.forEach(add);
  return Uint8List.fromList(ZipEncoder().encode(archive)!);
}

/// Made-up prose: the same [seed] always gives the same book.
List<List<String>> prose({
  int seed = 1,
  int chapters = 8,
  int paragraphs = 30,
}) {
  final r = Random(seed);
  const parts = ['ba', 'ren', 'to', 'li', 'sha', 'mo', 'ker', 'du', 'fe', 'win'];
  String word() =>
      [for (var i = 0; i <= r.nextInt(3); i++) parts[r.nextInt(10)]].join();
  String sentence() {
    final words = [for (var i = 0; i < 6 + r.nextInt(12); i++) word()].join(' ');
    final s = '${words[0].toUpperCase()}${words.substring(1)}';
    return r.nextInt(4) == 0 ? '"$s," don\'t say.' : '$s.';
  }

  return [
    for (var c = 0; c < chapters; c++)
      [
        for (var p = 0; p < paragraphs; p++)
          [for (var s = 0; s < 2 + r.nextInt(5); s++) sentence()].join(' '),
      ],
  ];
}

/// The same book as another shop would sell it: its own first and last pages,
/// curly quotes, a buyer's mark in every part, a few other spellings, and some
/// paragraphs cut in two.
List<List<String>> otherShop(List<List<String>> book) {
  final r = Random(99);
  String curly(String s) => s
      .replaceAllMapped(RegExp('"([^"]*)"'), (m) => '\u201C${m[1]}\u201D')
      .replaceAll("'", '\u2019');
  String respell(String s) => s
      .split(' ')
      .map((w) => r.nextInt(150) == 0 ? '${w}our' : w)
      .join(' ');
  return [
    ['Bought at Another Shop', 'Thank you for buying this book from us today.'],
    for (final c in book)
      [
        'Licensed to reader number 48213 of Another Shop',
        for (final p in c)
          if (r.nextInt(6) == 0 && p.contains('. ')) ...[
            respell(curly(p.substring(0, p.indexOf('. ') + 1))),
            respell(curly(p.substring(p.indexOf('. ') + 2))),
          ] else
            respell(curly(p)),
      ],
    ...prose(seed: 77, chapters: 1), // a taste of the writer's next book
  ];
}
