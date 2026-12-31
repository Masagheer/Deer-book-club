import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:archive/archive_io.dart';
import 'package:deer_bookclub_app/models/book.dart';
import 'package:deer_bookclub_app/models/book_progress.dart';
import 'package:deer_bookclub_app/screens/bookclub/completion/book_completion_service.dart';
import 'package:deer_bookclub_app/screens/bookclub/completion/completion_prompts.dart';
import 'package:deer_bookclub_app/screens/bookclub/completion/past_book_page.dart';
import 'package:deer_bookclub_app/screens/epub/reader/copies/epub_check.dart';
import 'package:deer_bookclub_app/screens/epub/reader/copies/own_copies.dart';
import 'package:deer_bookclub_app/screens/epub/reader/saved/saved_books_page.dart';
import 'package:deer_bookclub_app/screens/epub/reader/saved/saved_copy_service.dart';
import 'package:deer_bookclub_app/widgets/avatars/user_avatar.dart';
import 'package:deer_bookclub_app/widgets/club_page/club_book_tab.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'support/epub_file.dart';
import 'support/fake_backend.dart';

const clubId = '00000000-0000-0000-0000-0000000000c1';
const bookId = '00000000-0000-0000-0000-0000000000b1';
const layla = '00000000-0000-0000-0000-00000000000b';
const omar = '00000000-0000-0000-0000-00000000000c';
const newcomer = '00000000-0000-0000-0000-00000000000d';

final book = Book(
  path: '',
  title: 'Misery',
  author: 'Stephen King',
  id: bookId,
  bookclubId: clubId,
);

PastBook past({
  bool cleaned = false,
  DateTime? until,
  bool dropped = false,
  ReadingStatus? mine,
}) => PastBook(
  book: book,
  source: 'app',
  completedAt: DateTime.now().subtract(const Duration(days: 1)),
  cleanupAfter: until ?? DateTime.now().add(const Duration(days: 6)),
  cleaned: cleaned,
  dropped: dropped,
  mine: mine,
  avgRating: null,
  ratingCount: 0,
);

String at(int daysAgo) =>
    DateTime.now().toUtc().subtract(Duration(days: daysAgo)).toIso8601String();

final epub = epubFile(prose(chapters: 2));
const picture = 'https://pics.test/a.png';
final export = [
  {
    'id': 't1',
    'start': 3,
    'end': 9,
    'quote': 'I am your number one fan',
    'comments': [
      {
        'id': 'c1',
        'parent_id': null,
        'author_id': layla,
        'author': 'Layla',
        'avatar_url': 'pfp2',
        'body': 'Run!',
        'media_url': picture,
        'media_type': 'image',
        'created_at': '2026-12-01T10:00:00Z',
        'likes': 2,
        'liked_by_me': true,
      },
    ],
  },
];

void main() {
  late FakeBackend backend;
  late Directory home;

  setUp(() async {
    TestWidgetsFlutterBinding.ensureInitialized();
    home = Directory.systemTemp.createTempSync('deer');
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(
          const MethodChannel('plugins.flutter.io/path_provider'),
          (_) async => home.path,
        );
    // no font downloads: keep them waiting, the text uses the test font
    GoogleFonts.config.httpClient = MockClient(
      (_) => Completer<http.Response>().future,
    );
    backend = await FakeBackend.start();
    SharedPreferences.setMockInitialValues({});
    backend.answers.addAll({
      'export_book_comments': export,
      'my_book_copy': {'access': 'club', 'own_copies': false},
      'bookclub_book_progress': [
        {
          'user_id': myId,
          'progress': 1.0,
          'started_at': at(9),
          'finished_at': at(5),
        },
        {
          'user_id': layla,
          'progress': 1.0,
          'started_at': at(9),
          'finished_at': at(3),
        },
        {
          'user_id': omar,
          'progress': .42,
          'started_at': at(9),
          'dnf_at': at(2),
        },
      ],
      'bookclub_members': [
        for (final id in [myId, layla, omar])
          {'user_id': id, 'joined_at': at(30)},
        {'user_id': newcomer, 'joined_at': at(0)},
      ],
      'book_ratings': [
        {'user_id': layla, 'stars': 5},
      ],
      'profiles': [
        {'id': myId, 'username': 'Maram', 'avatar_url': 'pfp1'},
        {'id': layla, 'username': 'Layla', 'avatar_url': 'pfp2'},
        {'id': omar, 'username': 'Omar', 'avatar_url': 'pfp3'},
        {'id': newcomer, 'username': 'Latecomer', 'avatar_url': 'pfp4'},
      ],
    });
  });

  tearDown(() => home.deleteSync(recursive: true));

  File onPhone(String path) => File('${home.path}/deerbooks/$path');

  void epubOnPhone() => onPhone('$bookId.epub')
    ..createSync(recursive: true)
    ..writeAsBytesSync(epub);

  Future<int> save({int status = 200}) => http.runWithClient(
    () => SavedCopyService.save(
      PreparedSave(book, export, {picture}, null),
      (_, __) {},
    ),
    () => MockClient((_) async => http.Response('image', status)),
  );

  group('saved copy', () {
    test(
      'keeps the book, comments and pictures, and drops the reading file',
      () async {
        epubOnPhone();
        expect(await save(), 0);
        expect(await SavedCopyService.isSaved(bookId), isTrue);
        expect(onPhone('$bookId.epub').existsSync(), isFalse);

        final copy = (await SavedCopyService.load(bookId))!;
        final comment = copy.comments['t1']!.single;
        expect(comment.body, 'Run!');
        expect(comment.name, 'Layla');
        expect(File(comment.mediaUrl!).readAsStringSync(), 'image');
        expect((await SavedCopyService.listSaved()).single.title, 'Misery');
      },
    );

    test('everyone keeps their own profile picture', () async {
      epubOnPhone();
      const photo = 'https://pics.test/me.png';
      Map<String, Object?> by(String id, String? avatar) => {
        ...(export.first['comments'] as List).first as Map<String, Object?>,
        'id': id,
        'avatar_url': avatar,
      };
      final threads = [
        {
          ...export.first,
          'comments': [by('c1', 'pfp4'), by('c2', photo), by('c3', null)],
        },
      ];
      await http.runWithClient(
        () => SavedCopyService.save(
          PreparedSave(book, threads, {picture, photo}, null),
          (_, __) {},
        ),
        () => MockClient((r) async => http.Response(r.url.path, 200)),
      );

      final comments = (await SavedCopyService.load(bookId))!.comments['t1']!;
      expect(
        (avatarProvider(comments[0].avatar) as AssetImage).assetName,
        'assets/pfp_defaults/pfp4.png',
      );
      final saved = avatarProvider(comments[1].avatar) as FileImage;
      expect(saved.file.readAsStringSync(), '/me.png');
      expect(comments[2].avatar, isNull);
    });

    test('says when a picture could not be downloaded', () async {
      epubOnPhone();
      expect(await save(status: 503), 1);
      expect(await SavedCopyService.isSaved(bookId), isTrue);
    });

    test('a picture that was deleted before is not worth a retry', () async {
      epubOnPhone();
      expect(await save(status: 404), 0);
    });

    test('a save that fails leaves the old copy alone', () async {
      epubOnPhone();
      await save();
      onPhone('$bookId/book.epub').deleteSync(); // so loading the book fails
      backend.answers['bookclub_books'] = [
        {'epub_path': null},
      ];
      await expectLater(save(), throwsException);
      expect(await SavedCopyService.isSaved(bookId), isTrue);
      expect((await SavedCopyService.load(bookId))!.threads, hasLength(1));
      expect((await SavedCopyService.listSaved()), hasLength(1));
    });

    test('another member can open shared comments with their own book',
        () async {
      epubOnPhone();
      await save();
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(
            const MethodChannel('dev.fluttercommunity.plus/share'),
            (_) async => 'done',
          );
      await SavedCopyService.share(bookId, 'Misery: a/b');
      final zip = File('${home.path}/Misery ab - Deer Bookclub.zip');
      expect(zip.existsSync(), isTrue);

      // the book itself never goes along
      final names = ZipDecoder()
          .decodeBytes(zip.readAsBytesSync())
          .files
          .map((f) => f.name);
      expect(names, contains('comments.json'));
      expect(names, isNot(contains('book.epub')));

      await SavedCopyService.delete(bookId);
      backend.answers['my_book_copy'] = {'access': 'own', 'own_copies': true};
      await expectLater(
        SavedCopyService.receive(bookId, zip.path),
        throwsA(isA<NeedsOwnCopy>()),
      );
      final wrong = File('${home.path}/wrong.epub')
        ..writeAsBytesSync(epubFile(prose(seed: 9)));
      await expectLater(
        SavedCopyService.receive(bookId, zip.path, epubPath: wrong.path),
        throwsA(isA<EpubProblem>()),
      );
      expect(await SavedCopyService.isSaved(bookId), isFalse);

      final mine = File('${home.path}/mine.epub')..writeAsBytesSync(epub);
      await SavedCopyService.receive(bookId, zip.path, epubPath: mine.path);
      final comment = (await SavedCopyService.load(
        bookId,
      ))!.comments['t1']!.single;
      expect(comment.body, 'Run!');
      expect(comment.likedByMe, isFalse); // that like was the sender's
      expect(File(comment.mediaUrl!).readAsStringSync(), 'image');
      expect(onPhone('$bookId/book.epub').readAsBytesSync(), epub);

      await expectLater(
        SavedCopyService.receive('another-book', zip.path),
        throwsA(isA<WrongCopyException>()),
      );
      expect(await SavedCopyService.isSaved('another-book'), isFalse);
    });

    test(
      'a file from elsewhere is refused and writes nothing outside',
      () async {
        final evil = File('${home.path}/evil.zip')
          ..writeAsBytesSync(
            ZipEncoder().encode(
              Archive()
                ..addFile(ArchiveFile.string('../../escaped.txt', 'x'))
                ..addFile(ArchiveFile.string('manifest.json', '{}')),
            )!,
          );
        await expectLater(
          SavedCopyService.receive(bookId, evil.path),
          throwsA(isA<WrongCopyException>()),
        );
        expect(File('${home.path}/escaped.txt').existsSync(), isFalse);

        final text = File('${home.path}/notes.txt')..writeAsStringSync('hello');
        await expectLater(
          SavedCopyService.receive(bookId, text.path),
          throwsA(isA<WrongCopyException>()),
        );
        expect(await SavedCopyService.isSaved(bookId), isFalse);
      },
    );
  });

  test('the numbers for one book', () async {
    final results = await BookCompletionService.loadResults(
      bookId,
      clubId,
      closedAt: DateTime.now().subtract(const Duration(days: 1)),
    );
    final s = BookSummary.of(results);
    expect((s.members, s.finished, s.dnf), (3, 2, 1)); // not the latecomer
    expect(s.first!.name, 'Maram');
    expect(s.last!.name, 'Layla');
    expect(BookSummary.days(s.average!), '5 days');
    expect(BookSummary.of(const []).average, isNull);
  });

  /// Lets files, the fake server and animations all move on for a moment.
  Future<void> wait(WidgetTester t) => t.runAsync(() async {
    for (var i = 0; i < 40; i++) {
      await t.pump(const Duration(milliseconds: 250));
      await Future.delayed(const Duration(milliseconds: 10));
    }
  });

  Future<void> show(WidgetTester t, Widget page) async {
    await t.pumpWidget(MaterialApp(home: page));
    await wait(t);
  }

  testWidgets('past book: numbers, results, and a copy to save', (t) async {
    await show(t, PastBookPage(past: past()));
    expect(find.text('2 of 3'), findsOneWidget);
    expect(find.text('First to finish'), findsOneWidget);
    expect(find.text('42%'), findsOneWidget);
    expect(find.text('Latecomer'), findsNothing);
    expect(find.text('Save the book and comments'), findsOneWidget);
    expect(find.text('Share the comments'), findsNothing);
  });

  testWidgets('past book: with my own copy, only the comments are new', (t) async {
    backend.answers['my_book_copy'] = {'access': 'own'};
    await show(t, PastBookPage(past: past()));
    expect(find.text("Save the club's comments"), findsOneWidget);
    expect(find.textContaining('the book with'), findsNothing);
  });

  testWidgets('past book: a dropped one has no rating, but can be saved', (
    t,
  ) async {
    await show(t, PastBookPage(past: past(dropped: true)));
    expect(find.textContaining('Dropped '), findsOneWidget);
    expect(find.textContaining('Finished '), findsNothing);
    expect(find.text('Add rating'), findsNothing);
    expect(find.text('Save the book and comments'), findsOneWidget);
  });

  testWidgets('past book: after the shared copy is gone', (t) async {
    final gone = past(cleaned: true, until: DateTime(2026));
    await show(t, PastBookPage(past: gone));
    expect(find.text('Save the book and comments'), findsNothing);
    expect(find.text('Open shared comments'), findsOneWidget);
  });

  testWidgets('past book: a saved copy can be opened without internet', (
    t,
  ) async {
    onPhone('$bookId/manifest.json')
      ..createSync(recursive: true)
      ..writeAsStringSync('{}');
    backend.answers['bookclub_book_progress'] = (_) =>
        throw const SocketException('offline');
    await show(t, PastBookPage(past: past()));
    expect(find.text('Open saved copy'), findsOneWidget);
    expect(find.text('Share the comments'), findsOneWidget);
  });

  testWidgets('after a book closes: rating, then the offer to save, once', (
    t,
  ) async {
    backend.answers.addAll({
      'book_ratings': [], // not rated yet
      'bookclub_book_progress': [
        {'finished_at': at(5)},
      ],
      'bookclub_books': [
        {'epub_path': '$clubId/$bookId/book.epub'},
      ],
    });
    late BuildContext context;
    await t.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Builder(
            builder: (c) {
              context = c;
              return const SizedBox();
            },
          ),
        ),
      ),
    );
    CompletionPrompts.run(
      context: context,
      books: [past()],
      stillMounted: () => true,
    );
    await wait(t);
    expect(find.textContaining('Add a rating'), findsOneWidget);
    expect(find.byType(TextField), findsNothing); // stars only
    await t.tap(find.text('Skip'));
    await wait(t);
    expect(find.text('Save the book and comments'), findsOneWidget);
    await t.tap(find.text('Skip'));
    await wait(t);

    CompletionPrompts.run(
      context: context,
      books: [past()],
      stillMounted: () => true,
    );
    await wait(t);
    expect(find.textContaining('Add a rating'), findsNothing);
    expect(find.text('Save the book and comments'), findsNothing);
  });

  testWidgets('no current book: pick another one', (t) async {
    Future<void> section({required bool admin, PastBook? last}) => t.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: NoCurrentBook(
            uploading: false,
            onUpload: admin ? () {} : null,
            last: last,
          ),
        ),
      ),
    );
    await section(admin: true, last: past(mine: ReadingStatus.finished));
    expect(find.text('Upload a book'), findsOneWidget);
    expect(find.text('You finished Misery!'), findsOneWidget);
    await section(admin: false, last: past());
    expect(find.text('An admin will choose the next book.'), findsOneWidget);
    expect(find.text('Upload a book'), findsNothing);
    await section(admin: false, last: past(dropped: true));
    expect(find.text('Your bookclub dropped Misery'), findsOneWidget);
    await section(admin: false, last: past(mine: ReadingStatus.dnf));
    expect(find.text('Your bookclub finished Misery'), findsOneWidget);
    expect(find.text('You marked it as DNF.'), findsOneWidget);
    // an admin closed it while I was reading, or it isn't known
    for (final mine in [ReadingStatus.reading, null]) {
      await section(admin: false, last: past(mine: mine));
      expect(find.text('Your bookclub finished Misery'), findsOneWidget);
      expect(find.text('You marked it as DNF.'), findsNothing);
    }
    await section(admin: true);
    expect(find.text('No book selected'), findsOneWidget);
  });

  testWidgets('saved books: listed with their size, and can be deleted', (
    t,
  ) async {
    onPhone('$bookId/manifest.json')
      ..createSync(recursive: true)
      ..writeAsStringSync(
        jsonEncode({
          'book_id': bookId,
          'title': 'Misery',
          'author': 'Stephen King',
          'saved_at': '2026-12-20T10:00:00',
          'bytes': 5 * 1024 * 1024,
        }),
      );
    await show(t, const SavedBooksPage());
    expect(find.textContaining('5.0 MB'), findsOneWidget);
    await t.tap(find.byTooltip('Delete from this phone'));
    await wait(t);
    await t.tap(find.text('Delete'));
    await wait(t);
    expect(find.text('Misery'), findsNothing);
    expect(onPhone(bookId).existsSync(), isFalse);
  });
}
