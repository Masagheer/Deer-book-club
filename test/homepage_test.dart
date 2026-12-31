import 'dart:convert';
import 'dart:io';
import 'dart:ui' as ui;

import 'package:deer_bookclub_app/screens/bookclub/bookclub_details_page.dart';
import 'package:deer_bookclub_app/screens/homepage.dart';
import 'package:deer_bookclub_app/services/app_theme.dart';
import 'package:deer_bookclub_app/services/image_cache.dart';
import 'package:deer_bookclub_app/services/safety_service.dart';
import 'package:deer_bookclub_app/widgets/cards/club_result_card.dart';
import 'package:deer_bookclub_app/widgets/empty_state.dart';
import 'package:deer_bookclub_app/widgets/headers/main_header_tab.dart';
import 'package:deer_bookclub_app/widgets/home/home_club_cards.dart';
import 'package:deer_bookclub_app/widgets/popups/bookclub_join_popup.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'support/club_page.dart';
import 'support/fake_backend.dart';

/// Set SHOTS to a folder to also save pictures of the page.
final _shots = Platform.environment['SHOTS'];

Map<String, dynamic> _book(
  String id,
  String title,
  String author,
  int cover, {
  String status = 'completed',
  String? done,
  double? mine,
  String? finishedAt,
  int finishedBy = 0,
}) => {
  'id': id,
  'bookclub_id': clubId,
  'title': title,
  'author': author,
  'cover_url': 'http://pics/bookcover${cover == 1 ? '' : cover}.png',
  'epub_path': '',
  'status': status,
  'created_at': '2026-12-20T10:00:00Z',
  'completed_at': done,
  'mine': [
    if (mine != null)
      {'progress': mine, 'finished_at': finishedAt, 'dnf_at': null},
  ],
  'done': [
    {'count': finishedBy},
  ],
};

Map<String, dynamic> _club(
  String id,
  String name,
  int members,
  List<Map<String, dynamic>> books, {
  String role = 'member',
}) => {
  'role': role,
  'bookclubs': {
    'id': id,
    'name': name,
    'image_url': null,
    'people': [
      {'count': members},
    ],
    'faces': [
      for (final u in [myId, layla, omar].take(members)) {'user_id': u},
    ],
    'books': books,
  },
};

final _myClubs = [
  _club(clubId, 'Lovely books', 5, [
    _book('now', 'House of Hollow', 'Krystal Sutherland', 4,
        status: 'reading', mine: .42, finishedBy: 2),
    _book('b2', 'One Dark Window', 'Rachel Gillig', 1,
        done: '2026-11-28T10:00:00Z', mine: 1, finishedAt: '2026-11-20T10:00:00Z'),
    _book('b3', 'You Like It Darker', 'Stephen King', 2,
        done: '2026-10-28T10:00:00Z'),
    _book('b4', 'The Likeness', 'Tana French', 5, done: '2026-09-28T10:00:00Z'),
  ]),
  _club('c2', 'Axe and love', 2, [
    _book('b5', 'How to Sell a Haunted House', 'Grady Hendrix', 6,
        done: '2026-12-01T10:00:00Z'),
  ], role: 'owner'),
];

final _toJoin = [
  for (final (i, n) in ['Moonlit Readers', 'Desert Pages', 'Slow Tea'].indexed)
    {
      'id': 's$i',
      'name': n,
      'member_count': 12 - i,
      'interests': ['fantasy', 'mystery'],
      'approval_required': true,
    },
];

late FakeBackend _api;

void main() {
  setUpAll(() async {
    _api = await FakeBackend.start();
    GoogleFonts.breeSerif();
    for (final w in [400, 500, 600, 700]) {
      GoogleFonts.figtree(fontWeight: FontWeight(w));
    }
    await GoogleFonts.pendingFonts();
    final icons = Platform.environment['ICONS']; // font file, for the pictures
    if (icons != null) {
      final bytes = File(icons).readAsBytesSync();
      await (FontLoader('MaterialIcons')
            ..addFont(Future.value(ByteData.sublistView(bytes))))
          .load();
    }
    _api.answers['PUT user'] = {
      'id': myId,
      'aud': 'authenticated',
      'app_metadata': {},
      'user_metadata': {'username': 'reader', ...SafetyService.termsAccepted},
      'created_at': '2026-01-01T00:00:00Z',
    };
    await SafetyService.acceptTerms();
  });

  setUp(() async {
    await FakeBackend.start(); // forgets the last test's answers
    SharedPreferences.setMockInitialValues({});
    _api.answers['get_profiles_basic'] = [
      for (final (i, id) in [myId, layla, omar].indexed)
        {'id': id, 'username': 'reader$i', 'avatar_url': 'pfp${i + 2}'},
    ];
    _api.answers['GET profiles'] = {'id': myId, 'avatar_url': 'pfp2'};
    _api.answers['my_streak_summary'] = {
      'current': 2,
      'read_today': true,
      'today': '2026-12-31',
      'days': ['2026-12-30', '2026-12-31'],
    };
  });

  Future<void> open(WidgetTester t, {double height = 844, bool dark = false}) async {
    usePhoneFolder();
    t.view.physicalSize = Size(390, height) * 2;
    t.view.devicePixelRatio = 2;
    t.view.padding = const FakeViewPadding(top: 94, bottom: 48);
    addTearDown(t.view.reset);
    if (_shots != null) await t.runAsync(_fakePictures);
    await t.pumpWidget(RepaintBoundary(
      child: MaterialApp(
        debugShowCheckedModeBanner: false,
        theme: dark ? AppTheme.dark : AppTheme.light,
        home: const HomePage(),
      ),
    ));
    if (_shots != null) {
      await t.runAsync(() async {
        for (final e in find.byType(Image).evaluate()) {
          await precacheImage((e.widget as Image).image, e,
              onError: (_, __) {});
        }
      });
    }
    await settle(t);
  }

  Future<void> shot(WidgetTester t, String name) async {
    if (_shots == null) return;
    await t.runAsync(() async {
      final box = t.renderObject<RenderRepaintBoundary>(
          find.byType(RepaintBoundary).first);
      final image = await box.toImage(pixelRatio: 2);
      final png = await image.toByteData(format: ui.ImageByteFormat.png);
      File('$_shots/$name.png').writeAsBytesSync(png!.buffer.asUint8List());
    });
  }

  clubTest('shows my clubs, their books and clubs to join', (t) async {
    _api.answers['GET bookclub_members'] = _myClubs;
    _api.answers['find_bookclubs'] = _toJoin;
    await open(t, height: 1900);

    final now = t.widget<ReadingNowCard>(find.byType(ReadingNowCard));
    expect(now.item.book.title, 'House of Hollow');
    expect(find.text('42%'), findsOneWidget);
    expect(find.text('Continue reading'), findsOneWidget);
    expect(find.text('5 members · 3 books read'), findsOneWidget);
    expect(find.text('2 of 5 finished'), findsOneWidget);
    expect(find.text('Pick the next book'), findsOneWidget); // I own that one
    // the latest first, whichever club finished it
    final shelf = t.widget<FinishedShelf>(find.byType(FinishedShelf));
    expect([for (final (_, b) in shelf.books) b.book.id],
        ['b5', 'b2', 'b3', 'b4']);
    expect(find.byIcon(Icons.check_rounded), findsWidgets);
    expect(find.byType(ClubSpotlightCard), findsWidgets);
    expect(find.byType(EmptyState), findsNothing);
    await shot(t, 'full-light');
  });

  clubTest('dark mode', (t) async {
    _api.answers['GET bookclub_members'] = _myClubs;
    _api.answers['find_bookclubs'] = _toJoin;
    await open(t, height: 1900, dark: true);
    expect(find.byType(HomeClubCard), findsNWidgets(2));
    await shot(t, 'full-dark');
  });

  clubTest('nothing yet: next steps, never the sad book', (t) async {
    await open(t);
    expect(find.byType(EmptyState), findsNothing);
    expect(find.text('Add a book of your own'), findsOneWidget);
    expect(find.text('Start a bookclub'), findsOneWidget);
    await shot(t, 'new-reader');
    // the last card can be scrolled clear of the plus button
    await t.drag(find.byType(MainHeaderTab), Offset.zero);
    await t.ensureVisible(find.text('Start a bookclub'));
    await settle(t, times: 5);
    expect(t.getBottomLeft(find.text('Start a bookclub')).dy, lessThan(844 - 144));
  });

  clubTest('the search finds club books, and only then can be empty', (t) async {
    _api.answers['GET bookclub_members'] = _myClubs;
    await open(t);
    await t.enterText(find.byType(TextField), 'dark');
    await settle(t, times: 5);
    expect(find.text('One Dark Window'), findsOneWidget);
    expect(find.text('You Like It Darker'), findsOneWidget);
    expect(find.text('Stephen King · Lovely books'), findsOneWidget);
    await shot(t, 'search');

    await t.enterText(find.byType(TextField), 'zzz');
    await settle(t, times: 5);
    expect(find.byType(EmptyState), findsOneWidget);
    await shot(t, 'search-nothing');
    await t.enterText(find.byType(TextField), '');
    await settle(t, times: 5);
    expect(find.byType(EmptyState), findsNothing);
  });

  clubTest('the last answer shows when there is no internet', (t) async {
    _api.answers['GET bookclub_members'] = _myClubs;
    await open(t);
    expect(find.byType(ReadingNowCard), findsOneWidget);
    await t.pumpWidget(const SizedBox());
    _api.answers['GET bookclub_members'] = {'not': 'a list'}; // refused
    await open(t);
    expect(find.byType(ReadingNowCard), findsOneWidget);
  });

  clubTest('a suggested club opens the join popup, mine its page', (t) async {
    fillClub(_api);
    _api.query.clear();
    _api.answers['GET bookclub_members'] = _myClubs;
    _api.answers['find_bookclubs'] = _toJoin;
    _api.answers['get_bookclub_card'] = [
      {'id': 's0', 'name': 'Moonlit Readers', 'is_member': false},
    ];
    await open(t, height: 1900);
    await t.tap(find.text('Moonlit Readers'));
    await settle(t);
    expect(find.byType(BookclubJoinPopup), findsOneWidget);
    expect(find.byType(BookclubDetailsPage), findsNothing);
  });

  clubTest('my own books show how far I am, and all of them on request', (t) async {
    final books = [
      for (var i = 0; i < 8; i++)
        {'path': '/x/$myId/b$i.epub', 'title': 'Own $i', 'author': 'Me'},
    ];
    SharedPreferences.setMockInitialValues({
      'deerbooks_metadata_$myId': [for (final b in books) jsonEncode(b)],
      'epub_part_local_${myId}_b7.epub': .3,
    });
    await open(t, height: 1900);
    expect(find.text('Own 0'), findsOneWidget);
    expect(find.text('Own 7'), findsNothing);
    await shot(t, 'own-books');
    await t.tap(find.text('See all 8'));
    await settle(t, times: 5);
    expect(find.text('Own 7'), findsOneWidget);
    expect(find.text('30%'), findsOneWidget); // only the one that was opened
  });
}

/// Puts the bundled covers in memory under the web addresses of the test.
Future<void> _fakePictures() async {
  for (final n in ['', '2', '3', '4', '5', '6']) {
    final bytes = File('assets/bookcover$n.png').readAsBytesSync();
    for (final w in [kThumbWidth, kCoverWidth]) {
      final image =
          (await (await ui.instantiateImageCodec(bytes, targetWidth: w)).getNextFrame())
              .image;
      final key = await netImage('http://pics/bookcover$n.png', width: w)
          .obtainKey(ImageConfiguration.empty);
      PaintingBinding.instance.imageCache.putIfAbsent(
          key,
          () => OneFrameImageStreamCompleter(
              Future.value(ImageInfo(image: image))));
    }
  }
}
