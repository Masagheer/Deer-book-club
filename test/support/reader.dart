import 'dart:io';
import 'dart:ui' as ui;

import 'package:deer_bookclub_app/models/book.dart';
import 'package:deer_bookclub_app/screens/epub/epub_reader_page.dart';
import 'package:deer_bookclub_app/screens/epub/reader/services/epub_loader.dart';
import 'package:deer_bookclub_app/services/app_theme.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:path_provider/path_provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'club_page.dart';
import 'epub_file.dart';
import 'fake_backend.dart';

const hana = '00000000-0000-0000-0000-0000000000h1';
final _shots = Platform.environment['SHOTS']; // a folder for pictures
final _text = prose();
final _book = Book(
  path: '',
  title: 'The Quiet Deer',
  author: 'A. Writer',
  id: bookId,
  bookclubId: clubId,
);

late FakeBackend api;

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

int readerPage(WidgetTester t) =>
    t.widget<PageView>(find.byType(PageView)).controller!.page!.round();

Future<void> shot(WidgetTester t, String name) async {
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

/// Call first in main: the pages are measured with these.
void loadReaderFonts() {
  setUpAll(() async {
    TestWidgetsFlutterBinding.ensureInitialized();
    GoogleFonts.breeSerif();
    // The settings show these three, which the app downloads. Tests can't, so
    // another font stands in for them, saved as if it was downloaded before.
    usePhoneFolder();
    final folder = (await getApplicationSupportDirectory()).path;
    for (final (name, hash) in const [
      (
        'Literata',
        'df89561f5555d0674cee91736ee18d6f85ca50e6a280e53bec37507eae5706da',
      ),
      (
        'Merriweather',
        'a05a93f3e8c90b815dbecae2f7cc3973dd5100a2494d3f2546cb4d3ef4f94c8a',
      ),
      (
        'Lora',
        'e9b4141f57f365b3de9be91123b343311c4c292f063635d38b4bce7f6b19c052',
      ),
    ]) {
      File(
        'assets/fonts/Figtree-Regular.ttf',
      ).copySync('$folder/${name}_regular_$hash.ttf');
      GoogleFonts.getFont(name);
    }
    for (final w in [400, 500, 600, 700]) {
      GoogleFonts.figtree(fontWeight: FontWeight(w));
    }
    await GoogleFonts.pendingFonts();
  });
}

/// Opens the book at 40%, with a comment of mine at 5% and one at 90%.
void readerTest(
  String name,
  Future<void> Function(WidgetTester t) body, {
  bool dark = true,
  Size size = const Size(390, 844),
  void Function()? before, // change what the server answers
}) => testWidgets(name, (t) async {
  t.view
    ..physicalSize = size * 2
    ..devicePixelRatio = 2
    ..padding = const FakeViewPadding(top: 60, bottom: 48);
  addTearDown(t.view.reset);
  await t.runAsync(() async {
    api = await FakeBackend.start();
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
  api.answers
    ..['my_book_copy'] = {'access': 'club'}
    ..['GET bookclub_book_progress'] = [
      {'progress': 0.4},
    ]
    ..['GET comment_threads'] = [thread('t1', 0.05), thread('t2', 0.9)]
    ..['GET comments'] = [
      for (var i = 0; i < 12; i++) _comment(i),
      _comment(12, parent: 'c8', user: hana),
    ]
    ..['get_profiles_basic'] = [
      {'id': hana, 'username': 'Hana', 'avatar_url': 'pfp3'},
      {'id': myId, 'username': 'reader', 'avatar_url': 'pfp1'},
    ];
  before?.call();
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

/// What the live updates send when a notification is written.
Future<void> replyArrives(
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
        'sender_id': hana,
        'comment_text': text,
      },
    },
  });
  await settle(t, times: 10);
}
