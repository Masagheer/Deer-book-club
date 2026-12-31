import 'dart:io';

import 'package:deer_bookclub_app/screens/epub/reader/copies/epub_check.dart';
import 'package:deer_bookclub_app/screens/epub/reader/copies/text_map.dart';
import 'package:deer_bookclub_app/screens/epub/reader/services/epub_parser.dart';
import 'package:deer_bookclub_app/services/app_theme.dart';
import 'package:deer_bookclub_app/services/epub_metadata.dart';
import 'package:deer_bookclub_app/services/pdf/pdf_layout.dart';
import 'package:deer_bookclub_app/services/pdf/pdf_to_epub.dart';
import 'package:deer_bookclub_app/widgets/books/pick_book_file.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support/epub_file.dart';
import 'support/pdf_file.dart';

/// Lines of a page, [gap] apart, in a column 300 wide.
PdfPageLines page(List<String> lines) =>
    PdfPageLines([
      for (final (i, s) in lines.indexed)
        PdfLine(s.trimLeft(), s.startsWith(' ') ? 20 : 0,
            s.endsWith('.') ? 150 : 300, 500 - i * 12, 10),
    ]);

List<String> blocks(List<PdfPageLines> pages) => [
      for (final c in layOutBook(pages, const [], fallbackTitle: 'Book'))
        for (final b in c.blocks) b.text,
    ];

const filler = [
  ' Snow had come down in the night and the forest was',
  'so quiet that the deer could hear the river far below',
  'and the owl who lived above it.',
];

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late Directory temp;
  setUpAll(() {
    temp = Directory.systemTemp.createTempSync('pdf');
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(
            const MethodChannel('plugins.flutter.io/path_provider'),
            (_) async => temp.path);
  });
  tearDownAll(() => temp.deleteSync(recursive: true));

  String save(String name, List<int> bytes) =>
      (File('${temp.path}/$name')..writeAsBytesSync(bytes)).path;

  group('a whole PDF', () {
    final club = prose(chapters: 4);

    test('becomes an EPUB the club accepts as the same book', () async {
      final pdf = PdfToEpub();
      final path = await pdf.convert(save(
          'deer.pdf',
          pdfFile(printedBook(club),
              title: 'The Quiet Deer', author: 'A. Writer')));
      expect(path, endsWith('/deer.epub'));
      expect(pdf.progress.value, 1);

      final info = await readEpubMetadata(path!);
      expect((info.title, info.author, info.chapterCount),
          ('The Quiet Deer', 'A. Writer', 4));
      expect(info.coverJpg, isNotNull);

      final bytes = File(path).readAsBytesSync();
      final book = await EpubParser().parse(bytes);
      expect([for (final c in book.toc) c.title],
          ['Chapter 1', 'Chapter 2', 'Chapter 3', 'Chapter 4']);
      final text = bookText(book);
      expect(text, isNot(contains('THE QUIET DEER')));
      final all = {for (final c in club) ...c};
      final whole = text.split('\n').where(all.contains).length;
      expect(whole / all.length, greaterThan(0.9)); // paragraph for paragraph

      final map =
          TextMap.of(bookText(await EpubParser().parse(epubFile(club))));
      final same = await EpubCheck.compare(bytes, map);
      expect(same.map.match, greaterThan(0.95));
      await expectLater(
          EpubCheck.compare(epubFile(prose(seed: 9)), await EpubCheck.mapOf(path)),
          throwsA(isA<EpubProblem>()));
    });

    test('uses its bookmarks as chapters', () async {
      final pages = printedBook(club, titles: false);
      final path = await PdfToEpub().convert(save(
          'marks.pdf',
          pdfFile(pages, bookmarks: [
            ('Snow', 0),
            ('Thaw (and rain)', pages.length ~/ 2),
          ])));
      final book = await EpubParser().parse(File(path!).readAsBytesSync());
      expect([for (final c in book.toc) c.title], ['Snow', 'Thaw (and rain)']);
      expect((await readEpubMetadata(path)).title, 'marks'); // has no title
    });

    test('says why it can\'t be used', () async {
      Future<String> why(String name, List<int> bytes) async {
        try {
          await PdfToEpub().convert(save(name, bytes));
        } on EpubProblem catch (e) {
          return e.message;
        }
        return 'fine';
      }

      expect(await why('scan.pdf', pdfFile([[], [], []])), contains('scan'));
      expect(await why('x.pdf', 'not a pdf'.codeUnits), contains('damaged'));
      expect(await why('l.pdf', File('test/support/locked.pdf').readAsBytesSync()),
          contains('password'));
    });

    test('can be stopped', () async {
      final pdf = PdfToEpub()..cancel();
      expect(await pdf.convert(save('c.pdf', pdfFile(printedBook(club)))), null);
    });

    test('is known by what is in it, not only by its name', () {
      expect(PdfToEpub.isPdf(save('a.bin', pdfFile([[]]))), isTrue);
      expect(PdfToEpub.isPdf(save('a.epub', epubFile(club))), isFalse);
    });
  });

  group('putting pages back together', () {
    test('a paragraph goes on over the page, past numbers and notes', () {
      const night = ['first', 'second', 'third', 'fourth'];
      final pages = [
        for (var i = 0; i < 4; i++)
          PdfPageLines([
            PdfLine('${i + 11} The Quiet Deer', 0, 90, 550, 8),
            ...page([
              for (final l in filler)
                l.replaceAll('the', 'the ${night[i]}'),
            ]).lines,
            PdfLine('She walked ${'on ' * i}because standing still in weather',
                20, 300, 464, 10),
            PdfLine('1. The owl is ${'very ' * i}right.', 0, 90, 40, 7),
          ]),
        page(['like this was a bad idea.']),
      ];
      final got = blocks(pages);
      expect(got.join('\n'), isNot(contains('The Quiet Deer')));
      expect(got.last, '1. The owl is very very very right.');
      expect(
          got,
          contains('She walked on on on because standing still in weather like '
              'this was a bad idea.'));
    });

    test('words cut at the end of a line are whole again', () {
      expect(
          blocks([
            page([
              ' The deer was won\u0002',
              'dering about the well-',
              'known owl, who said—',
              'nothing. A well-known habit.',
            ]),
          ]).single,
          'The deer was wondering about the well-known owl, who said—nothing. '
          'A well-known habit.');
    });

    test('the list of contents is not taken for the chapters', () {
      final chapters = layOutBook([
        const PdfPageLines([
          PdfLine('Contents', 0, 60, 500, 16),
          PdfLine('Chapter 1 . . . . . . . . 2', 0, 300, 470, 10),
          PdfLine('Chapter 2 . . . . . . . . 3', 0, 300, 458, 10),
          PdfLine('Chapter 3 . . . . . . . . 4', 0, 300, 446, 10),
        ]),
        for (var i = 1; i <= 3; i++)
          PdfPageLines([
            PdfLine('Chapter $i', 100, 160, 540, 16),
            ...page(filler).lines,
          ]),
      ], const [], fallbackTitle: 'Book');
      expect([for (final c in chapters) c.title],
          ['Contents', 'Chapter 1', 'Chapter 2', 'Chapter 3']);
    });

    /// Eight chapters of two and a half pages, with [title] above each one.
    List<String> chaptersOf(PdfLine Function(int n, double y) title,
        {bool newPage = false, List<PdfPageLines> front = const []}) {
      final words = prose(seed: 3, chapters: 1, paragraphs: 200).single;
      final pages = <List<PdfLine>>[[]];
      var y = 540.0, w = 0;
      void room(double need) {
        if (y - need > 60) return;
        pages.add([]);
        y = 540;
      }

      for (var n = 1; n <= 8; n++) {
        if (newPage && pages.last.isNotEmpty) {
          pages.add([]);
          y = 540;
        }
        y -= 24;
        room(60);
        pages.last.add(title(n, y));
        y -= 36;
        for (var i = 0; i < 100; i++) {
          room(12);
          final end = i % 5 == 4;
          pages.last.add(PdfLine('${words[w++ % 200].split('.').first}${end ? '.' : ''}',
              i % 5 == 0 ? 20 : 0, end ? 150 : 300, y, 10));
          y -= 12;
        }
      }
      return [
        for (final c in layOutBook(
            [...front, for (final p in pages) PdfPageLines(p)], const [],
            fallbackTitle: 'Book'))
          c.title,
      ];
    }

    const names = [
      'Snow', 'The River', 'Owl Light', 'Thaw', 'A Long Way', 'Hunger', //
      'The Fence', 'Home',
    ];
    const volume = PdfPageLines([PdfLine('Volume 1', 120, 180, 300, 10)]);

    test('chapters are found when their titles are as small as the text', () {
      final all = ['Volume 1', ...names];
      expect(
          chaptersOf((n, y) => PdfLine(names[n - 1], 0, 60, y, 10, bold: true),
              front: [volume]),
          all);
      expect(
          chaptersOf((n, y) => PdfLine(names[n - 1], 120, 180, y, 10),
              newPage: true, front: [volume]),
          all);
      expect(
          chaptersOf((n, y) => PdfLine('$n', 147, 153, y, 10), front: [volume]),
          ['Volume 1', for (var n = 1; n <= 8; n++) 'Chapter $n']);
    });

    test('the list of contents tells which lines are chapters', () {
      expect(
          chaptersOf((n, y) => PdfLine(names[n - 1], 120, 180, y, 10), front: [
            volume,
            PdfPageLines([
              const PdfLine('Contents', 120, 180, 540, 10),
              for (final (i, t) in names.indexed)
                PdfLine(t, 0, 60, 500 - i * 12, 10),
            ]),
          ]).where(names.contains),
          names);
    });

    test('Arabic written back to front is turned around', () {
      final line = LineBuilder();
      for (final (i, c) in 'رمقلا'.runes.indexed) {
        line.add(c, left: i * 5, right: i * 5 + 5, base: 0, size: 10);
      }
      line.add('.'.runes.single, left: -5, right: 0, base: 0, size: 10);
      expect(line.finish().single.text, 'القمر.');
    });
  });

  testWidgets('shows that it is working, and gives the EPUB back', (t) async {
    final pdf = save('ui.pdf', pdfFile(printedBook(prose(chapters: 2))));
    Object? got;
    await t.pumpWidget(MaterialApp(
      theme: AppTheme.light,
      home: Builder(
        builder: (context) => TextButton(
          onPressed: () async {
            try {
              got = await convertPdf(context, pdf);
            } catch (e) {
              got = e;
            }
          },
          child: const Text('go'),
        ),
      ),
    ));
    await t.tap(find.text('go'));
    await t.pump();
    expect(find.text('Turning your PDF into an EPUB'), findsOneWidget);
    expect(find.text('Cancel'), findsOneWidget);
    for (var i = 0; i < 100 && got == null; i++) {
      await t.runAsync(() => Future.delayed(const Duration(milliseconds: 50)));
      await t.pump(const Duration(milliseconds: 300));
    }
    expect(got, endsWith('/ui.epub'));
    await t.pumpAndSettle();
    expect(find.text('Cancel'), findsNothing);
  });
}
