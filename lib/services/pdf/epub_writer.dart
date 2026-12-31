import 'dart:convert';
import 'dart:typed_data';

import 'package:archive/archive.dart';

import 'pdf_layout.dart';

const _escape = HtmlEscape();

/// Packs [chapters] into an EPUB: one page for each, a table of contents and
/// the [cover] (a JPEG).
Uint8List writeEpub(
  List<PdfChapter> chapters, {
  required String title,
  required String author,
  String language = 'en',
  Uint8List? cover,
}) {
  final archive = Archive();
  void addBytes(String name, List<int> data, {bool compress = true}) =>
      archive.addFile(
          ArchiveFile(name, data.length, data)..compress = compress);
  void add(String name, String text) => addBytes(name, utf8.encode(text));

  final name = _escape.convert(title);
  final rtl = const {'ar', 'he', 'fa', 'ur'}.contains(language);
  final ids = [for (var i = 0; i < chapters.length; i++) 'c${i + 1}'];

  // readers look for this one first, and it may not be compressed
  addBytes('mimetype', ascii.encode('application/epub+zip'), compress: false);
  add('META-INF/container.xml', '''<?xml version="1.0" encoding="UTF-8"?>
<container version="1.0" xmlns="urn:oasis:names:tc:opendocument:xmlns:container">
<rootfiles><rootfile full-path="OEBPS/content.opf" media-type="application/oebps-package+xml"/></rootfiles>
</container>''');
  add('OEBPS/content.opf', '''<?xml version="1.0" encoding="UTF-8"?>
<package xmlns="http://www.idpf.org/2007/opf" unique-identifier="id" version="2.0">
<metadata xmlns:dc="http://purl.org/dc/elements/1.1/" xmlns:opf="http://www.idpf.org/2007/opf">
<dc:title>$name</dc:title>
<dc:creator>${_escape.convert(author)}</dc:creator>
<dc:language>$language</dc:language>
<dc:identifier id="id">pdf:${_escape.convert(title)}</dc:identifier>
${cover == null ? '' : '<meta name="cover" content="cover"/>'}
</metadata>
<manifest>
<item id="ncx" href="toc.ncx" media-type="application/x-dtbncx+xml"/>
<item id="css" href="book.css" media-type="text/css"/>
${cover == null ? '' : '<item id="cover" href="cover.jpg" media-type="image/jpeg"/>'}
${[for (final id in ids) '<item id="$id" href="$id.xhtml" media-type="application/xhtml+xml"/>'].join('\n')}
</manifest>
<spine toc="ncx"${rtl ? ' page-progression-direction="rtl"' : ''}>
${[for (final id in ids) '<itemref idref="$id"/>'].join('\n')}
</spine>
</package>''');

  final toc = StringBuffer();
  var open = 0; // entries that are still waiting for the ones inside them
  for (final (i, c) in chapters.indexed) {
    final level = i == 0 ? 0 : c.level.clamp(0, open);
    for (; open > level; open--) {
      toc.write('</navPoint>');
    }
    toc.write('<navPoint id="n${i + 1}" playOrder="${i + 1}"><navLabel><text>'
        '${_escape.convert(c.title)}</text></navLabel>'
        '<content src="${ids[i]}.xhtml"/>');
    open++;
  }
  toc.write('</navPoint>' * open);
  add('OEBPS/toc.ncx', '''<?xml version="1.0" encoding="UTF-8"?>
<ncx xmlns="http://www.daisy.org/z3986/2005/ncx/" version="2005-1">
<head><meta name="dtb:uid" content="pdf:$name"/></head>
<docTitle><text>$name</text></docTitle>
<navMap>$toc</navMap>
</ncx>''');
  add('OEBPS/book.css', 'h1 { text-align: center } p { margin: 0 0 0.6em }');
  if (cover != null) addBytes('OEBPS/cover.jpg', cover, compress: false);

  for (final (i, c) in chapters.indexed) {
    final body = [
      for (final b in c.blocks)
        b.heading
            ? '<h1>${_escape.convert(b.text)}</h1>'
            : '<p>${_escape.convert(b.text)}</p>',
    ].join('\n');
    add('OEBPS/${ids[i]}.xhtml', '''<?xml version="1.0" encoding="UTF-8"?>
<html xmlns="http://www.w3.org/1999/xhtml" xml:lang="$language"${rtl ? ' dir="rtl"' : ''}>
<head><title>${_escape.convert(c.title)}</title><link rel="stylesheet" type="text/css" href="book.css"/></head>
<body>
$body
</body>
</html>''');
  }
  return Uint8List.fromList(ZipEncoder().encode(archive)!);
}
