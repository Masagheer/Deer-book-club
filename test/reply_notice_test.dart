import 'dart:io';
import 'dart:ui' as ui;

import 'package:deer_bookclub_app/models/book.dart';
import 'package:deer_bookclub_app/screens/epub/epub_reader_page.dart';
import 'package:deer_bookclub_app/screens/epub/reader/comments/reply_notice.dart';
import 'package:deer_bookclub_app/screens/epub/reader/services/epub_loader.dart';
import 'package:deer_bookclub_app/services/app_theme.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'support/club_page.dart';
import 'support/epub_file.dart';
import 'support/fake_backend.dart';

const _hana = '00000000-0000-0000-0000-0000000000h1';
final _shots = Platform.environment['SHOTS']; // a folder for pictures
final _text = prose();
final _book = Book(
  path: '',
  title: 'The Quiet Deer',
  author: 'A. Writer',
  id: bookId,
  bookclubId: clubId,
);

late FakeBackend _api;

Map<String, dynamic> _comment(int i, {String? parent, String? user}) => {
  'id': 'c$i',
  'parent_id': parent,
  'user_id': user ?? myId,
  'body': 'comment number $i',
  'media_url': null,
  'media_type': null,
  'created_at': '2026-12-27T12:00:00Z',
  'comment_likes': [],
};

/// What the live updates send when a notification is written.
Future<void> _arrives(
  WidgetTester t, {
  String id = 'n1',
  String type = 'book_reply',
  String thread = 't1',
  String book = bookId,
  String text = 'I was holding my breath too',
}) async {
  final channel = Supabase.instance.client
      .getChannels()
      // ignore: invalid_use_of_internal_member
      .firstWhere((c) => c.topic.contains('book-replies'));
  channel.trigger('insert', {
    'data': {
      'schema': 'public',
      'table': 'notifications',
      'commit_timestamp': '2027-01-01T12:00:00Z',
      'type': 'INSERT',
      'errors': null,
      'columns': [
        for (final c in [
          'id',
          'type',
          'thread_id',
          'book_id',
          'comment_id',
          'sender_id',
          'comment_text',
        ])
          {'name': c, 'type': 'text'},
      ],
      'record': {
        'id': id,
        'type': type,
        'thread_id': thread,
        'book_id': book,
        'comment_id': 'c12',
        'sender_id': _hana,
        'comment_text': text,
      },
    },
  });
  await settle(t, times: 10);
}

int _page(WidgetTester t) =>
    t.widget<PageView>(find.byType(PageView)).controller!.page!.round();

Future<void> _shot(WidgetTester t, String name) async {
  if (_shots == null) return;
  await t.runAsync(() async {
    for (final e in find.byType(Image).evaluate()) {
      await precacheImage((e.widget as Image).image, e, onError: (_, __) {});
    }
  });
  await t.pump();
  await t.runAsync(() async {
    final box = t.renderObject<RenderRepaintBoundary>(
      find.byType(RepaintBoundary).first,
    );
    final image = await box.toImage(pixelRatio: 2);
    final png = await image.toByteData(format: ui.ImageByteFormat.png);
    File('$_shots/$name.png').writeAsBytesSync(png!.buffer.asUint8List());
  });
}

void main() {
  setUpAll(() async {
    TestWidgetsFlutterBinding.ensureInitialized();
    GoogleFonts.breeSerif();
    for (final w in [400, 500, 600, 700]) {
      GoogleFonts.figtree(fontWeight: FontWeight(w));
    }
    await GoogleFonts.pendingFonts();
  });

  /// Opens the book at 40%, with a comment of mine at 5% and one at 90%.
  void readerTest(
    String name,
    Future<void> Function(WidgetTester t) body, {
    bool dark = true,
    Size size = const Size(390, 844),
  }) => testWidgets(name, (t) async {
    t.view
      ..physicalSize = size * 2
      ..devicePixelRatio = 2
      ..padding = const FakeViewPadding(top: 60, bottom: 48);
    addTearDown(t.view.reset);
    await t.runAsync(() async {
      _api = await FakeBackend.start();
      SharedPreferences.setMockInitialValues({});
      await AppTheme.load();
      AppTheme.set(dark ? ThemeMode.dark : ThemeMode.light);
      usePhoneFolder();
      (await EpubLoader.clubFile(bookId))
        ..createSync(recursive: true)
        ..writeAsBytesSync(epubFile(_text));
    });
    final total = _text.expand((c) => c).fold(0, (a, p) => a + p.length + 1);
    Map<String, dynamic> thread(String id, double at) => {
      'id': id,
      'start_char': (total * at).round(),
      'end_char': (total * at).round() + 40,
      'quote': 'I’ve tried to be patient all the morning',
      'created_by': myId,
      'comments': [
        {'count': 12},
      ],
    };
    _api.answers
      ..['my_book_copy'] = {'access': 'club'}
      ..['GET bookclub_book_progress'] = [
        {'progress': 0.4},
      ]
      ..['GET comment_threads'] = [thread('t1', 0.05), thread('t2', 0.9)]
      ..['GET comments'] = [
        for (var i = 0; i < 12; i++) _comment(i),
        _comment(12, parent: 'c8', user: _hana),
      ]
      ..['get_profiles_basic'] = [
        {'id': _hana, 'username': 'Hana', 'avatar_url': 'pfp3'},
        {'id': myId, 'username': 'reader', 'avatar_url': 'pfp1'},
      ];
    await t.pumpWidget(
      RepaintBoundary(
        child: MaterialApp(
          debugShowCheckedModeBanner: false,
          theme: dark ? AppTheme.dark : AppTheme.light,
          home: EpubReaderPage(book: _book),
        ),
      ),
    );
    for (var i = 0; i < 10; i++) {
      await settle(t);
      if (find.byType(PageView).evaluate().isNotEmpty) break;
    }
    // turn to a later page; 6 seconds also hides the bars
    t.widget<PageView>(find.byType(PageView)).controller!.jumpToPage(20);
    await t.pump(const Duration(seconds: 6));
    await settle(t, times: 10);
    await body(t);
    await t.pumpWidget(const SizedBox());
    await t.runAsync(Supabase.instance.client.removeAllChannels);
    await t.pump(const Duration(minutes: 1));
  });

  for (final dark in [true, false]) {
    readerTest('View reply opens it over my page (dark: $dark)', dark: dark, (
      t,
    ) async {
      await _arrives(t);
      expect(find.text('Hana replied to you'), findsOneWidget);
      final where = t.widget<Text>(find.textContaining('holding my breath'));
      expect(
        where.data,
        matches(RegExp(r'^Page \d+: “I was holding my breath too”$')),
      );
      await _shot(t, 'notice-${dark ? 'dark' : 'light'}');

      final page = where.data!.split(':').first;
      await t.tap(find.text('View reply'));
      await settle(t);

      expect(find.byType(ReplyNotice), findsNothing);
      expect(find.text('$page. Your book stays on page 21'), findsOneWidget);
      expect(_page(t), 20);
      // the new reply is far down the list, and still on screen
      expect(find.text('comment number 12').hitTestable(), findsOneWidget);
      expect(_api.bodies('PATCH', 'notifications'), [
        {'is_read': true},
      ]);
      await _shot(t, 'sheet-${dark ? 'dark' : 'light'}');

      await t.tap(find.byIcon(Icons.close));
      await settle(t);
      expect(_page(t), 20);
    });
  }

  readerTest('it stays 8 seconds, and waits while something covers it', (
    t,
  ) async {
    await _arrives(t);
    await t.pump(const Duration(seconds: 5));
    showDialog<void>(
      context: t.element(find.byType(PageView)),
      builder: (_) => const Text('settings'),
    );
    await settle(t, times: 10);
    await t.pump(const Duration(seconds: 30));
    Navigator.of(t.element(find.text('settings'))).pop();
    await settle(t, times: 10);
    expect(find.byType(ReplyNotice), findsOneWidget);
    await t.pump(const Duration(seconds: 3));
    await settle(t, times: 15);
    expect(find.byType(ReplyNotice), findsNothing);
    expect(_api.bodies('PATCH', 'notifications'), isEmpty); // still new
  });

  readerTest('a swipe up removes it, and the next one follows', (t) async {
    await _arrives(t);
    await _arrives(t, id: 'n2', text: 'older');
    await _arrives(t, id: 'n3', text: 'Sent a sticker');
    expect(find.byType(ReplyNotice), findsOneWidget);
    await t.fling(find.byType(ReplyNotice), const Offset(0, -200), 1500);
    await settle(t, times: 20);
    // only the latest of a conversation, and no quotes around a sticker
    expect(
      find.textContaining(RegExp(r'^Page \d+: Sent a sticker$')),
      findsOneWidget,
    );
  });

  readerTest('says nothing about other things', (t) async {
    await _arrives(t, type: 'book_comment');
    await _arrives(t, book: 'another-book');
    await _arrives(t, thread: 't2'); // a part I haven't reached
    await _arrives(t, thread: 'gone');
    expect(find.byType(ReplyNotice), findsNothing);
  });

  readerTest('not while that conversation is open', (t) async {
    await _arrives(t);
    await t.tap(find.text('View reply'));
    await settle(t);
    await _arrives(t, id: 'n2');
    await t.tap(find.byIcon(Icons.close));
    await settle(t);
    expect(find.byType(ReplyNotice), findsNothing);
  });

  readerTest(
    'fits a small phone with large letters, below the top bar',
    size: const Size(320, 568),
    (t) async {
      t.platformDispatcher.textScaleFactorTestValue = 1.6;
      addTearDown(t.platformDispatcher.clearTextScaleFactorTestValue);
      await t.tapAt(const Offset(160, 300)); // shows the bars
      await settle(t, times: 10);
      await _arrives(t);
      expect(t.takeException(), isNull);
      expect(t.getTopLeft(find.byType(ReplyNotice)).dy, greaterThan(30 + 56));
      await _shot(t, 'small');
    },
  );
}
