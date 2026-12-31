import 'dart:io';

import 'package:deer_bookclub_app/screens/Account/share_passes_page.dart';
import 'package:deer_bookclub_app/screens/bookclub/book_source_page.dart';
import 'package:deer_bookclub_app/services/app_theme.dart';
import 'package:deer_bookclub_app/services/epub_service.dart';
import 'package:deer_bookclub_app/services/share_passes.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';

import 'support/club_page.dart';
import 'support/epub_file.dart';
import 'support/fake_backend.dart';

/// Set SHOTS to a folder to save pictures of the pages there.
final shots = Platform.environment['SHOTS'];

Map<String, dynamic> person(String id, String name,
        {bool on = true, DateTime? ends, int runs = 1}) =>
    {
      'id': id,
      'username': name,
      'avatar_url': null,
      'has_pass': on,
      'ends_at': ends?.toUtc().toIso8601String(),
      'runs': runs,
    };

void main() {
  setUpAll(() async {
    TestWidgetsFlutterBinding.ensureInitialized();
    GoogleFonts.breeSerif();
    for (final w in [400, 500, 600, 700, 800]) {
      GoogleFonts.figtree(fontWeight: FontWeight(w));
    }
    await GoogleFonts.pendingFonts();
    final icons = File('${Platform.environment['FLUTTER_ROOT']}/bin/cache/'
        'artifacts/material_fonts/MaterialIcons-Regular.otf');
    if (shots != null && icons.existsSync()) {
      final bytes = icons.readAsBytesSync();
      await (FontLoader('MaterialIcons')
            ..addFont(Future.value(ByteData.sublistView(bytes))))
          .load();
    }
  });

  final now = DateTime.now();
  final inFive = DateTime(now.year, now.month, now.day + 5);

  Future<void> phone(WidgetTester t, Widget home) async {
    t.view.physicalSize = const Size(780, 1688);
    t.view.devicePixelRatio = 2;
    addTearDown(t.view.reset);
    await t.pumpWidget(MaterialApp(
        key: UniqueKey(), // a new start each time
        debugShowCheckedModeBanner: false, theme: AppTheme.light, home: home));
    await settle(t);
  }

  Future<void> shot(WidgetTester t, String name) async {
    if (shots == null) return;
    await expectLater(
        find.byType(MaterialApp), matchesGoldenFile('$shots/$name.png'));
  }

  test('the last day is the whole day, and then it has ended', () {
    final pass = SharePass(true, SharePass.endOf(inFive));
    expect(pass.lastDay, inFive);
    expect((pass.works, pass.ended), (true, false));
    expect(pass.line, startsWith('Until ${inFive.day} '));
    final over = SharePass(true, SharePass.endOf(DateTime(2020, 1, 5)));
    expect((over.works, over.line), (false, 'Ended 5 Jan 2020'));
    expect(const SharePass(true).line, 'On, no end date');
  });

  testWidgets('finding someone and turning it on', (t) async {
    final api = (await t.runAsync(FakeBackend.start))!;
    api.answers['share_pass_people'] = (body) => body['p_query'] == ''
        ? [
            person('a', 'layla.reads', ends: SharePass.endOf(inFive)),
            person('b', 'omar'),
            person('c', 'yusuf', ends: DateTime(2026, 1, 6)),
          ]
        : [person(layla, 'noor_and_books', on: false, runs: 0)];
    await phone(t, const SharePassesPage());
    expect(find.text('People you picked'), findsOneWidget);
    expect(find.text('On, no end date'), findsOneWidget);
    await shot(t, 'people');

    await t.enterText(find.byType(TextField), 'noor');
    await settle(t);
    await t.tap(find.text('noor_and_books'));
    await settle(t);
    expect(find.text('They don\'t run a bookclub yet'), findsOneWidget);
    await t.tap(find.text('Save')); // nothing changed yet
    await settle(t);
    expect(api.bodies('POST', 'set_share_pass'), isEmpty);
    await t.tap(find.text('On'));
    await settle(t);
    await t.tap(find.text('Save'));
    await settle(t);
    expect(api.bodies('POST', 'set_share_pass').single,
        {'p_user': layla, 'p_on': true, 'p_ends_at': null});
  });

  testWidgets('a date can be picked, and it can be turned off', (t) async {
    final api = (await t.runAsync(FakeBackend.start))!;
    SharePassPerson who(SharePass pass) =>
        SharePassPerson(layla, 'layla.reads', null, pass, 1);
    await phone(t, SharePassPage(person: who(const SharePass(true))));
    await t.tap(find.text('On until a date'));
    await settle(t);
    await t.tap(find.text('OK')); // a week from today
    await settle(t);
    await shot(t, 'person');
    await t.tap(find.text('Save'));
    await settle(t);
    final sent = api.bodies('POST', 'set_share_pass').single as Map;
    expect(DateTime.parse(sent['p_ends_at'] as String).toLocal(),
        DateTime(now.year, now.month, now.day + 8));

    api.calls.clear();
    await phone(t,
        SharePassPage(person: who(SharePass(true, SharePass.endOf(inFive)))));
    await t.tap(find.text('Off'));
    await settle(t);
    await t.tap(find.text('Save'));
    await settle(t);
    expect(api.bodies('POST', 'set_share_pass').single,
        {'p_user': layla, 'p_on': false, 'p_ends_at': null});
  });

  testWidgets('with a pass there is nothing to confirm', (t) async {
    BookSource? result;
    final pass = SharePass(true, SharePass.endOf(inFive));
    await phone(
      t,
      Builder(
        builder: (context) => TextButton(
          onPressed: () async => result = await Navigator.push<BookSource>(
              context,
              MaterialPageRoute(
                  builder: (_) => BookSourcePage(shared: true, pass: pass))),
          child: const Text('go'),
        ),
      ),
    );
    await t.tap(find.text('go'));
    await settle(t);
    expect(find.text('I\'m allowed to share this book'), findsNothing);
    await shot(t, 'adding');
    await t.tap(find.text('Add the book'));
    await settle(t);
    expect((result!.isShared, result!.pass), (true, true));
  });

  clubTest('sharing the current book uses the pass', (t) async {
    final api = (await t.runAsync(FakeBackend.start))!;
    usePhoneFolder();
    fillClub(api);
    api.answers['my_book_copy'] = {
      'access': 'club',
      'own_copies': true,
      'can_check': true,
      'copy_url': 'https://a.test/x',
    };
    api.answers['my_share_pass'] = {'on': true, 'ends_at': null};
    await openClub(t, size: const Size(390, 1500));
    await t.tap(find.byIcon(Icons.auto_stories_rounded));
    await settle(t);
    await t.tap(find.text('Edit'));
    await settle(t);
    await t.tap(find.text('How members get it'));
    await settle(t);
    await t.tap(find.text('Share my file'));
    await settle(t);
    await t.tap(find.text('Save').last);
    await settle(t);
    expect(api.bodies('POST', 'share_with_pass').single, {'p_book': bookId});
    expect(api.bodies('POST', 'set_book_shared'), isEmpty);
  });

  test('a new document goes to the club in one step', () async {
    final api = await FakeBackend.start();
    usePhoneFolder();
    api.answers['book.epub'] = {'Id': 'f', 'Key': 'k'};
    api.answers['add_club_document'] = {
      'id': bookId,
      'bookclub_id': clubId,
      'title': 'Notes',
      'author': 'A',
      'epub_path': 'x',
    };
    final dir = Directory.systemTemp.createTempSync('picked');
    addTearDown(() => dir.deleteSync(recursive: true));
    final file = File('${dir.path}/a.epub')..writeAsBytesSync(epubFile(prose()));
    await EpubService().uploadBookToBookclub(
        bookclubId: clubId, epubPath: file.path, shared: true, withPass: true);
    final sent = api.bodies('POST', 'add_club_document').single as Map;
    expect(sent.keys.toSet(), {
      'p_id', 'p_club', 'p_title', 'p_author', 'p_cover_url', 'p_epub_path',
      'p_chapters', 'p_map',
    });
    expect(api.bodies('POST', 'add_club_book'), isEmpty);
  });
}
