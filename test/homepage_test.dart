import 'dart:convert';
import 'dart:io';
import 'dart:ui' as ui;

import 'package:deer_bookclub_app/screens/bookclub/bookclub_details_page.dart';
import 'package:deer_bookclub_app/screens/homepage.dart';
import 'package:deer_bookclub_app/services/app_theme.dart';
import 'package:deer_bookclub_app/services/image_cache.dart';
import 'package:deer_bookclub_app/services/reading_time_service.dart';
import 'package:deer_bookclub_app/services/safety_service.dart';
import 'package:deer_bookclub_app/widgets/empty_state.dart';
import 'package:deer_bookclub_app/widgets/headers/main_header_tab.dart';
import 'package:deer_bookclub_app/widgets/home/home_club_tabs.dart';
import 'package:deer_bookclub_app/widgets/popups/bookclub_join_popup.dart';
import 'package:deer_bookclub_app/widgets/theme/theme_snap.dart';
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
      if (i == 1) 'request_status': 'pending',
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
    ReadingTimeService.resetQueue();
    _api.answers['get_profiles_basic'] = [
      for (final (i, id) in [myId, layla, omar].indexed)
        {'id': id, 'username': 'reader$i', 'avatar_url': 'pfp${i + 2}'},
    ];
    _api.answers['GET profiles'] = {'id': myId, 'avatar_url': 'pfp2'};
    _api.answers['my_streak_summary'] = {
      'current': 3,
      'read_today': true,
      'today': '2027-01-01',
      'days': ['2026-12-27', '2026-12-28', '2026-12-30', '2026-12-31', '2027-01-01'],
    };
    await ReadingTimeService.setGoal(20);
    _api.answers['my_reading_seconds_today'] = 12 * 60;
    String ago(int hours) => DateTime.now()
        .toUtc().subtract(Duration(hours: hours, minutes: 5)).toIso8601String();
    _api.answers['GET bookclub_book_progress'] = [
      for (final (i, id) in [layla, omar].indexed)
        {'user_id': id, 'bookclub_book_id': 'now', 'finished_at': ago(2 + i)},
    ];
    _api.answers['GET comments'] = [
      for (var i = 0; i < 3; i++) {'book_id': 'now', 'created_at': ago(5 + i)},
    ];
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
        builder: (_, child) => ThemeSnap(child: child!),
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

    // my clubs' books and my own are one row
    expect(find.text('Currently reading'), findsOneWidget);
    expect(find.bySemanticsLabel('42% read'), findsOneWidget);
    expect(find.text('Add a book'), findsOneWidget);
    // today's circle: 12 of 20 minutes
    expect(find.text('3 day streak'), findsOneWidget);
    expect(find.text('12'), findsOneWidget);
    expect(find.text('8 more minutes to reach today\'s goal'), findsOneWidget);
    // the first club is open, with its book and the finished ones
    expect(find.text('5 members · 2 finished this book'), findsOneWidget);
    expect(find.text('Reading now'), findsOneWidget);
    expect(find.text('One Dark Window'), findsOneWidget);
    // news: the latest first, then what I have to do
    expect(find.text('reader1 and 1 other finished House of Hollow'),
        findsOneWidget);
    expect(find.text('3 new comments on House of Hollow'), findsOneWidget);
    expect(find.text('2h'), findsOneWidget);
    expect(find.text('Pick the next book'), findsOneWidget); // I own that one
    expect(find.text('Join'), findsNWidgets(2));
    expect(find.text('Requested'), findsOneWidget);
    expect(find.byType(EmptyState), findsNothing);
    await shot(t, 'full-light');

    await t.tap(find.text('Axe and love').first); // the other club's tab
    await settle(t);
    expect(find.text('2 members · between books'), findsOneWidget);
    expect(find.text('How to Sell a Haunted House'), findsOneWidget);
    expect(find.text('One Dark Window'), findsNothing);
  });

  clubTest('dark mode', (t) async {
    _api.answers['GET bookclub_members'] = _myClubs;
    _api.answers['find_bookclubs'] = _toJoin;
    await open(t, height: 1900, dark: true);
    expect(find.byType(HomeClubTabs), findsOneWidget);
    await shot(t, 'full-dark');
  });

  clubTest('nothing yet: next steps, never the sad book', (t) async {
    _api.answers['my_reading_seconds_today'] = 0;
    _api.answers['my_streak_summary'] = {
      'current': 0, 'read_today': false, 'today': '2027-01-01', 'days': [],
    };
    await open(t);
    expect(find.byType(EmptyState), findsNothing);
    expect(find.text('Add a book'), findsOneWidget);
    expect(find.text('Read a page to start a streak'), findsOneWidget);
    expect(find.byType(HomeClubTabs), findsNothing);
    expect(find.text('New in your bookclubs'), findsNothing);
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
    expect(find.text('Reading now'), findsOneWidget);
    await t.pumpWidget(const SizedBox());
    _api.answers['GET bookclub_members'] = {'not': 'a list'}; // refused
    await open(t);
    expect(find.text('Reading now'), findsOneWidget);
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
    await t.tap(find.text('See all'));
    await settle(t, times: 5);
    expect(find.text('Own 7'), findsOneWidget);
    expect(find.text('30%'), findsOneWidget); // only the one that was opened
  });

  clubTest('club books and my own share the row, large text fits', (t) async {
    t.platformDispatcher.textScaleFactorTestValue = 1.6;
    addTearDown(t.platformDispatcher.clearTextScaleFactorTestValue);
    SharedPreferences.setMockInitialValues({
      'deerbooks_metadata_$myId': [
        jsonEncode({'path': '/x/$myId/b0.epub', 'title': 'Own 0', 'author': 'Me'}),
      ],
    });
    _api.answers['GET bookclub_members'] = _myClubs;
    _api.answers['find_bookclubs'] = _toJoin;
    await open(t, height: 1900);
    final club = t.getTopLeft(find.text('House of Hollow').first);
    final own = t.getTopLeft(find.text('Own 0'));
    expect(own.dy, club.dy);
    expect(own.dx, greaterThan(club.dx));
    await shot(t, 'large-text');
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
