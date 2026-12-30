import 'dart:convert';
import 'dart:io';
import 'dart:math';

import 'package:deer_bookclub_app/models/book.dart';
import 'package:deer_bookclub_app/screens/Account/book_files_page.dart';
import 'package:deer_bookclub_app/screens/bookclub/book_source_page.dart';
import 'package:deer_bookclub_app/screens/epub/epub_reader_page.dart';
import 'package:deer_bookclub_app/screens/epub/reader/bookmarks/bookmarks.dart';
import 'package:deer_bookclub_app/screens/epub/reader/copies/epub_check.dart';
import 'package:deer_bookclub_app/screens/epub/reader/copies/own_copies.dart';
import 'package:deer_bookclub_app/screens/epub/reader/copies/own_copy_page.dart';
import 'package:deer_bookclub_app/screens/epub/reader/copies/text_map.dart';
import 'package:deer_bookclub_app/screens/epub/reader/highlights/highlights.dart';
import 'package:deer_bookclub_app/screens/epub/reader/services/epub_loader.dart';
import 'package:deer_bookclub_app/screens/epub/reader/services/epub_parser.dart';
import 'package:deer_bookclub_app/services/app_theme.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'support/club_page.dart';
import 'support/epub_file.dart';
import 'support/fake_backend.dart';

final club = prose();
final clubEpub = epubFile(club);
final shopEpub = epubFile(otherShop(club));

Future<String> textOf(List<int> epub) async =>
    bookText(await EpubParser().parse(epub as dynamic));

Map<String, dynamic> access(String file,
        {bool own = true, bool shared = false, String? link}) =>
    {
      'access': file,
      'own_copies': own,
      'shared': shared,
      'can_check': true,
      'copy_url': link,
    };

final book = Book(
  path: '',
  title: 'The Quiet Deer',
  author: 'A. Writer',
  id: bookId,
  bookclubId: clubId,
);

void main() {
  setUpAll(() async {
    TestWidgetsFlutterBinding.ensureInitialized();
    GoogleFonts.breeSerif();
    for (final w in [400, 500, 600, 700, 800]) {
      GoogleFonts.figtree(fontWeight: FontWeight(w));
    }
    await GoogleFonts.pendingFonts();
  });

  group('matching', () {
    late String clubText, shopText;
    late TextMap map;
    setUpAll(() async {
      clubText = await textOf(clubEpub);
      shopText = await textOf(shopEpub);
      map = TextMap.fromJson(
          jsonDecode(jsonEncode(TextMap.of(clubText).toJson())));
    });

    test('the very same file needs no counting', () {
      final same = CopyMap.align(map, clubText);
      expect((same.match, same.isSame), (1, true));
      expect(same.toCopy(1234), 1234);
    });

    test('the same book from another shop matches, and every quote is found',
        () {
      final copy = CopyMap.align(map, shopText);
      expect(copy.match, greaterThan(0.85));
      expect(copy.isSame, isFalse);

      final r = Random(5);
      var exact = 0;
      var farthest = 0;
      const tries = 400;
      for (var i = 0; i < tries; i++) {
        final start = r.nextInt(clubText.length - 80);
        var end = start + 15 + r.nextInt(60);
        final line = clubText.indexOf('\n', start); // a passage is in one block
        if (line != -1 && line < end) end = line;
        if (end - start < 12) {
          exact++;
          continue;
        }
        final quote = clubText.substring(start, end);
        final at = copy.locate(start, end, quote);
        final found = shopText
            .substring(at.start, min(at.end, shopText.length))
            .replaceAll(RegExp('[\u201C\u201D]'), '"')
            .replaceAll('\u2019', "'");
        if (found == quote) exact++;
        farthest = max(farthest, (copy.toCopy(start) - at.start).abs());
        // a comment made here lands in the same place in the club's text
        expect((copy.toClub(at.start) - start).abs(), lessThan(60));
      }
      expect(exact / tries, greaterThan(0.75)); // the rest has other spelling
      expect(farthest, lessThan(120));
    });

    test('other books, samples and locked files are refused, saying why',
        () async {
      Future<String> why(List<int> epub) async {
        try {
          await EpubCheck.compare(epub as dynamic, map);
        } on EpubProblem catch (e) {
          return e.message;
        }
        return 'accepted';
      }

      expect(await why(clubEpub), 'accepted');
      expect(await why(shopEpub), 'accepted');
      expect(
          await why(epubFile(prose(seed: 2), title: 'Dune', author: 'F. H.')),
          allOf(contains('"Dune" by F. H.'), contains('different book')));
      expect(await why(epubFile(club.take(3).toList())),
          contains('only part of'));
      expect(await why(utf8.encode('hello')), contains('isn\'t an EPUB'));
      expect(await why(epubFile([[' ']])), contains('no text'));

      String encryption(String way, String file) =>
          '<encryption><EncryptedData><EncryptionMethod Algorithm="$way"/>'
          '<CipherData><CipherReference URI="$file"/></CipherData>'
          '</EncryptedData></encryption>';
      expect(
          await why(epubFile(club, extra: {
            'META-INF/encryption.xml': encryption(
                'http://www.w3.org/2001/04/xmlenc#aes128-cbc',
                'OEBPS/c0.xhtml'),
          })),
          contains('DRM'));
      // scrambled fonts are normal in books without a lock
      expect(
          await why(epubFile(club, extra: {
            'META-INF/encryption.xml': encryption(
                'http://www.idpf.org/2008/embedding', 'OEBPS/font.otf'),
          })),
          'accepted');
    });

    test('a book without spaces between words works too', () {
      final r = Random(3);
      String line() => String.fromCharCodes(
          [for (var i = 0; i < 40; i++) 0x4E00 + r.nextInt(3000)]);
      final text = [for (var i = 0; i < 50; i++) line()].join('\n');
      final copy = CopyMap.align(TextMap.of(text), '${line()}\n$text');
      expect(copy.match, greaterThan(0.95));
      expect(copy.toCopy(500), 541);
    });

    test('a long novel is checked quickly and its landmarks stay small', () {
      final text = [
        for (final c in prose(chapters: 40, paragraphs: 80)) c.join('\n'),
      ].join('\n');
      expect(text.length, greaterThan(600000));
      final clock = Stopwatch()..start();
      final big = TextMap.of(text);
      final copy = CopyMap.align(big, 'A new first page.\n$text');
      expect(clock.elapsed, lessThan(const Duration(seconds: 10)));
      expect(copy.match, greaterThan(0.99));
      expect(copy.toCopy(400000), 400018);
      expect(jsonEncode(big.toJson()).length, lessThan(150000));
    });
  });

  group('on the phone', () {
    late FakeBackend api;
    late Directory temp;
    late TextMap map;

    setUp(() async {
      api = await FakeBackend.start();
      SharedPreferences.setMockInitialValues({});
      usePhoneFolder();
      temp = Directory.systemTemp.createTempSync('picked');
      addTearDown(() => temp.deleteSync(recursive: true));
      map = TextMap.of(await textOf(clubEpub));
      api.answers['book_text_maps'] = [
        {'map': map.toJson()},
      ];
      api.answers['my_book_copy'] = access('own');
    });

    String picked(String name, List<int> bytes) =>
        (File('${temp.path}/$name')..writeAsBytesSync(bytes)).path;

    test('without a copy the book stays closed; with one it opens', () async {
      await expectLater(
          EpubLoader.load(book), throwsA(isA<NeedsOwnCopy>()));
      await OwnCopies.add(bookId, picked('deer.epub', shopEpub));
      final loaded = await EpubLoader.load(book);
      expect(loaded.bytes, shopEpub);
      expect(loaded.club!.hash, map.hash);
      expect((await OwnCopies.find(bookId))!.name, 'deer.epub');
      // the check happens here: nothing about my file is sent
      expect(api.calls.where((c) => c.method != 'GET' && c.name != 'my_book_copy'),
          isEmpty);

      await OwnCopies.remove(bookId);
      await expectLater(
          EpubLoader.load(book), throwsA(isA<NeedsOwnCopy>()));
    });

    test('a wrong file leaves my earlier copy alone', () async {
      await OwnCopies.add(bookId, picked('deer.epub', shopEpub));
      await expectLater(
        OwnCopies.add(bookId, picked('x.epub', epubFile(prose(seed: 2)))),
        throwsA(isA<EpubProblem>()),
      );
      expect((await EpubLoader.load(book)).bytes, shopEpub);
    });

    test('the club\'s file already on this phone is only for who may read it',
        () async {
      final file = await EpubLoader.clubFile(bookId);
      file
        ..createSync(recursive: true)
        ..writeAsBytesSync(clubEpub);
      await expectLater(
          EpubLoader.load(book), throwsA(isA<NeedsOwnCopy>()));
      expect(file.existsSync(), isFalse);

      // the switch is off, or I added the book
      file.writeAsBytesSync(clubEpub);
      api.answers['my_book_copy'] = access('club');
      expect((await EpubLoader.load(book)).bytes, clubEpub);
      // from now on also without internet
      api.answers['my_book_copy'] =
          (_) => throw const SocketException('offline');
      expect((await EpubLoader.load(book)).bytes, clubEpub);
    });

    test('my place, bookmarks and highlights follow me to another copy',
        () async {
      final clubText = await textOf(clubEpub);
      final shopText = await textOf(shopEpub);
      final at = clubText.indexOf(club[5][3]);
      final words = club[5][3].substring(0, 20);
      final now = DateTime(2026);
      SharedPreferences.setMockInitialValues({Places.posKey(bookId): at});
      await BookmarkStore.save(bookId, [
        ReaderBookmark(
            id: 'b', charOffset: at, section: '', excerpt: '', createdAt: now),
      ]);
      await HighlightStore.save(bookId, [
        ReaderHighlight(
            id: 'h', start: at, end: at + 20, colorIndex: 0, text: words,
            createdAt: now),
      ]);
      Future<(int, int, int)> places() async {
        final prefs = await SharedPreferences.getInstance();
        final h = (await HighlightStore.load(bookId)).single;
        expect(h.end - h.start, closeTo(20, 2));
        return (
          prefs.getInt(Places.posKey(bookId))!,
          (await BookmarkStore.load(bookId)).single.charOffset,
          h.start,
        );
      }

      await OwnCopies.add(bookId, picked('deer.epub', shopEpub));
      final (_, copy) = await EpubCheck.open(shopEpub, map);
      await Places.enter(bookId, copy);
      final moved = await places();
      final there = shopText.indexOf(words
          .replaceAll("'", '\u2019')
          .replaceFirst('"', '\u201C'));
      expect(there, isNot(at));
      expect(moved.$3, there);
      expect(moved.$1, closeTo(there, 60));

      await Places.enter(bookId, copy); // opening again changes nothing
      expect(await places(), moved);

      await OwnCopies.remove(bookId); // back to the club's text
      final back = await places();
      expect(back.$1, closeTo(at, 60));
      expect(back.$3, closeTo(at, 60));
    });

    testWidgets('opening the book asks for my copy, then opens it', (t) async {
      api.answers['my_book_copy'] = access('own', link: 'https://shop.test/deer');
      api.answers['comment_threads'] = [];
      await t.pumpWidget(MaterialApp(home: EpubReaderPage(book: book)));
      await settle(t);
      expect(find.byType(OwnCopyPage), findsOneWidget);
      expect(find.text('Opens shop.test'), findsOneWidget);
      expect(find.text('Choose my EPUB'), findsOneWidget);
      // not opening it must not touch my progress
      expect(api.bodies('POST', 'bookclub_book_progress'), isEmpty);

      await t.runAsync(
          () => OwnCopies.add(bookId, picked('deer.epub', shopEpub)));
      Navigator.of(t.element(find.byType(OwnCopyPage))).pop(true);
      await settle(t, times: 120);
      expect(find.byType(OwnCopyPage), findsNothing);
      expect(find.text('Opening book…'), findsNothing);
      await t.pumpWidget(const SizedBox());
      await t.runAsync(Supabase.instance.client.removeAllChannels);
      await t.pump(const Duration(minutes: 1));
    });

    clubTest('the current book says whether my copy is here', (t) async {
      fillClub(api, role: 'member');
      api.answers['my_book_copy'] = access('own');
      await openClub(t);
      await t.tap(find.byIcon(Icons.auto_stories_rounded));
      await settle(t);
      await t.dragFrom(const Offset(195, 600), const Offset(0, -560));
      await settle(t);
      expect(find.text('Add your copy'), findsOneWidget);
    });

    clubTest('the owner can change how members get the book', (t) async {
      fillClub(api);
      api.answers['my_book_copy'] = access('club', link: 'https://a.test/x');
      await openClub(t, size: const Size(390, 1500));
      await t.tap(find.byIcon(Icons.auto_stories_rounded));
      await settle(t);
      await t.tap(find.text('Edit'));
      await settle(t);
      await t.tap(find.text('How members get it'));
      await settle(t);
      await t.tap(find.text('Share my file'));
      await settle(t);
      await t.tap(find.text('I\'m allowed to share this book'));
      await settle(t);
      await t.tap(find.text('Save').last);
      await settle(t);
      expect(api.bodies('POST', 'set_book_shared').single,
          {'p_book': bookId, 'p_on': true});
    });

    clubTest('books with a shared file look like before', (t) async {
      fillClub(api, role: 'member');
      api.answers['my_book_copy'] = access('club', own: false);
      await openClub(t);
      await t.tap(find.byIcon(Icons.auto_stories_rounded));
      await settle(t);
      expect(find.text('Add your copy'), findsNothing);
      expect(find.text('Your copy'), findsNothing);
    });
  });

  testWidgets('adding a book needs a real link, or a promise', (t) async {
    BookSource? result;
    await t.pumpWidget(MaterialApp(
      home: Builder(
        builder: (context) => TextButton(
          onPressed: () async => result = await Navigator.push<BookSource>(
              context,
              MaterialPageRoute(builder: (_) => const BookSourcePage())),
          child: const Text('go'),
        ),
      ),
    ));
    await t.tap(find.text('go'));
    await t.pumpAndSettle();
    await t.enterText(find.byType(TextFormField), 'not a link');
    await t.pump();
    expect(find.text('That doesn\'t look like a link'), findsOneWidget);
    await t.tap(find.text('Add the book'));
    await t.pumpAndSettle();
    expect(result, isNull);
    await t.enterText(find.byType(TextFormField), 'gutenberg.org/ebooks/1342');
    await t.pump();
    await t.tap(find.text('Add the book'));
    await t.pumpAndSettle();
    expect(result!.link, 'https://gutenberg.org/ebooks/1342');
    expect(result!.isShared, isFalse);

    result = null;
    await t.tap(find.text('go'));
    await t.pumpAndSettle();
    await t.tap(find.text('Share my file'));
    await t.pumpAndSettle();
    await t.tap(find.text('Add the book'));
    await t.pumpAndSettle();
    expect(result, isNull); // not without confirming
    await t.ensureVisible(find.text('I\'m allowed to share this book'));
    await t.tap(find.text('I\'m allowed to share this book'));
    await t.pumpAndSettle();
    await t.tap(find.text('Add the book'));
    await t.pumpAndSettle();
    expect(result!.isShared, isTrue);
  });

  testWidgets('the switch for the whole app is saved', (t) async {
    final api = await t.runAsync(FakeBackend.start);
    await t.pumpWidget(MaterialApp(
      theme: AppTheme.light,
      home: const BookFilesPage(ownCopies: true),
    ));
    await settle(t);
    await t.tap(find.text('The owner\'s file for everyone'));
    await settle(t);
    await t.tap(find.text('Save'));
    await settle(t);
    expect(api!.bodies('POST', 'set_own_copies').single, {'p_on': false});
  });
}
