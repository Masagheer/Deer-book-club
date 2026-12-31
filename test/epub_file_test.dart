import 'dart:convert';
import 'dart:io';

import 'package:archive/archive.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:image/image.dart' as img;

import 'package:deer_bookclub_app/screens/epub/reader/copies/epub_check.dart';
import 'package:deer_bookclub_app/screens/epub/reader/services/epub_parser.dart';
import 'package:deer_bookclub_app/services/epub_file.dart';
import 'package:deer_bookclub_app/services/epub_metadata.dart';

import 'support/epub_file.dart' show epubFile;

/// An EPUB 3 made of exactly these [files], with the .opf at [opf].
List<int> _zip(Map<String, Object> files, {String opf = 'content.opf'}) {
  final archive = Archive();
  final all = {
    'META-INF/container.xml':
        '<container xmlns="urn:oasis:names:tc:opendocument:xmlns:container">'
            '<rootfiles><rootfile full-path="$opf"/></rootfiles></container>',
    ...files,
  };
  all.forEach((name, content) {
    final data = content is String ? utf8.encode(content) : content as List<int>;
    archive.addFile(ArchiveFile(name, data.length, data));
  });
  return ZipEncoder().encode(archive)!;
}

String _opf(String manifest, String spine) =>
    '<package xmlns="http://www.idpf.org/2007/opf" version="3.0">'
    '<metadata xmlns:dc="http://purl.org/dc/elements/1.1/">'
    '<dc:title>Deer</dc:title><dc:creator>Ann</dc:creator></metadata>'
    '<manifest>$manifest</manifest><spine>$spine</spine></package>';

String _page(String id, String href) =>
    '<item id="$id" href="$href" media-type="application/xhtml+xml"/>';

String _nav({String properties = 'nav', String href = 'nav.xhtml'}) =>
    '<item id="nav" href="$href" properties="$properties" '
    'media-type="application/xhtml+xml"/>';

String _navPage(String list) =>
    '<html xmlns="http://www.w3.org/1999/xhtml" '
    'xmlns:epub="http://www.idpf.org/2007/ops"><head/><body>$list</body></html>';

const _text = '<html><body><p>Hello reader.</p></body></html>';

void main() {
  Future<(List<String>, List<(String, int?)>)> read(List<int> zip) async {
    final book = await EpubParser().parse(zip as dynamic);
    return (
      [for (final c in book.chapters) for (final b in c.blocks) b.text],
      [for (final t in book.toc) (t.title, t.charOffset)],
    );
  }

  test('an EPUB 3 with everything in the top folder opens', () async {
    final (text, toc) = await read(_zip({
      'content.opf': _opf('${_nav()}${_page('a', 'a.xhtml')}${_page('b', 'b.xhtml')}',
          '<itemref idref="a"/><itemref idref="b"/>'),
      'nav.xhtml': _navPage('<nav epub:type="toc"><ol>'
          '<li><a href="a.xhtml">One</a></li><li><a href="b.xhtml">Two</a></li></ol></nav>'),
      'a.xhtml': _text,
      'b.xhtml': _text,
    }));
    expect(text, ['Hello reader.', 'Hello reader.']);
    expect(toc, [('One', 0), ('Two', 14)]);
  });

  test('small mistakes are skipped: missing files, odd names, odd contents',
      () async {
    final (text, toc) = await read(_zip(opf: 'a/b/book.opf', {
      'a/b/book.opf': _opf(
          '${_nav(properties: 'scripted nav', href: '../nav/toc.xhtml')}'
              '${_page('one', 'text/page%20one.xhtml')}${_page('gone', 'gone.xhtml')}'
              '${_page('two', '100%.xhtml')}<item id="x"/>'
              '<item id="css" href="gone.css" media-type="text/css"/>',
          '<itemref idref="one"/><itemref idref="gone"/><itemref idref="two"/>'
              '<itemref idref="nobody"/>'),
      'a/nav/toc.xhtml': _navPage(
          '<nav epub:type="landmarks"><ol><li><a href="x">No</a></li></ol></nav>'
          '<nav epub:type="toc"><h1>Contents</h1><ol>'
          '<li><span>Part</span><ol><li><a href="../b/text/page%20one.xhtml#top">One</a></li></ol></li>'
          '<li><a href="../b/gone.xhtml">Gone</a></li>'
          '<li><a href="../b/100%.xhtml">Two</a></li></ol></nav>'),
      'a/b/text/page one.xhtml': _text,
      'a/b/100%.xhtml': [...utf8.encode('<p>Caf'), 0xE9, ...utf8.encode('</p>')],
    }));
    expect(text, ['Hello reader.', 'Caf\uFFFD']);
    expect(toc, [('One', 0), ('Two', 14)]);
  });

  test('a book without a table of contents gets a plain list', () async {
    final (text, toc) = await read(_zip({
      'content.opf': _opf(_page('a', 'a.xhtml'), '<itemref idref="a"/>'),
      'a.xhtml': _text,
    }));
    expect(text, ['Hello reader.']);
    expect(toc, [('Section 1', 0)]);
  });

  group('on the phone', () {
    late Directory temp;
    setUp(() => temp = Directory.systemTemp.createTempSync('epub_file'));
    tearDown(() => temp.deleteSync(recursive: true));
    String save(List<int> bytes) =>
        (File('${temp.path}/b.epub')..writeAsBytesSync(bytes)).path;

    test('the cover of an EPUB 3 is found, a damaged one is left out',
        () async {
      List<int> book(List<int> cover) => _zip({
            'content.opf': _opf(
                '${_page('a', 'a.xhtml')}<item id="c" href="c.png" '
                    'properties="cover-image" media-type="image/png"/>',
                '<itemref idref="a"/>'),
            'a.xhtml': _text,
            'c.png': cover,
          });
      final info =
          await readEpubMetadata(save(book(img.encodePng(img.Image(20, 30)))));
      expect((info.title, info.author), ('Deer', 'Ann'));
      final cover = img.decodeJpg(info.coverJpg!)!;
      expect((cover.width, cover.height), (20, 30));
      expect((await readEpubMetadata(save(book([1, 2, 3])))).coverJpg, isNull);
    });

    test('a book without a name is called unknown', () async {
      final info = await readEpubMetadata(save(_zip({
        'content.opf': '<package><manifest>${_page('a', 'a.xhtml')}</manifest>'
            '<spine><itemref idref="a"/></spine></package>',
        'a.xhtml': _text,
      })));
      expect((info.title, info.author), ('Unknown Title', 'Unknown Author'));
    });

    test('a file that can\'t be read says why', () async {
      Future<String> why(List<int> bytes) async {
        try {
          await EpubCheck.canRead(save(bytes));
          return 'fine';
        } on EpubProblem catch (e) {
          return e.message;
        }
      }

      expect(await why(epubFile([['Hello.']])), 'fine');
      expect(await why(utf8.encode('not a book')), contains('damaged'));
      expect(await why(_zip({'content.opf': _opf('', '')})),
          contains('only pictures'));
      expect(
          await why(epubFile([['Hello.']], extra: {
            'META-INF/encryption.xml': '<EncryptedData>'
                '<CipherReference URI="OEBPS/c0.xhtml"/></EncryptedData>',
          })),
          contains('locked by the shop'));
    });
  });

  test('a file without a book in it is refused', () {
    expect(() => EpubFile.read(_zip({'a.txt': 'x'})), throwsFormatException);
  });
}
