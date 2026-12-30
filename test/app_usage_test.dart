import 'dart:io';
import 'dart:ui' show PlatformDispatcher;

import 'package:deer_bookclub_app/screens/Account/account_settings.dart';
import 'package:deer_bookclub_app/screens/Account/app_stats_page.dart';
import 'package:deer_bookclub_app/services/app_theme.dart';
import 'package:deer_bookclub_app/services/app_usage.dart';
import 'package:deer_bookclub_app/widgets/popups/app_feedback.dart';
import 'package:deer_bookclub_app/widgets/theme/app_colors.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:http/http.dart' as http;
import 'package:package_info_plus/package_info_plus.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'support/fake_backend.dart';

final _today = DateTime(2026, 12, 30);

Map<String, dynamic> stats({bool empty = false}) => {
      'since': '2026-11-20',
      'active': empty
          ? {'today': 0, 'week': 0, 'week_before': 0, 'month': 0, 'days_a_week': null}
          : {'today': 14, 'week': 31, 'week_before': 26, 'month': 58, 'days_a_week': 3.4},
      'daily': [
        for (var i = 29; i >= 0; i--)
          {
            'day': _today.subtract(Duration(days: i)).toIso8601String(),
            'people': empty ? 0 : [6, 9, 8, 12, 17, 15, 14][(34 - i) % 7],
          },
      ],
      'accounts': {'total': 74, 'week': 9, 'week_before': 11, 'month': 33},
      'deleted_month': 2,
      'quiet': 11,
      'retention': [
        {'days': 1, 'joined': empty ? 0 : 40, 'stayed': empty ? 0 : 26},
        {'days': 7, 'joined': empty ? 0 : 32, 'stayed': empty ? 0 : 14},
        {'days': 30, 'joined': 0, 'stayed': 0},
      ],
      'steps': {
        'phones': empty ? 0 : 48,
        'signed_in': empty ? 0 : 33,
        'accounts': empty ? 0 : 33,
        'in_club': empty ? 0 : 24,
        'reading': empty ? 0 : 15,
      },
      'clubs': {'total': 12, 'active_week': 7},
      'readers_week': 22,
      'uses': {
        'read': 34, 'commented': 21, 'rated': 9, //
        'invited': 6, 'started_club': 4, 'goodreads': 12,
      },
      'books_month': {'finished': 17, 'dropped': 5},
      'reading_minutes': {'week': 2460, 'week_before': 2100},
      'feedback': empty
          ? {'count': 0, 'average': null, 'stars': [0, 0, 0, 0, 0], 'notes': []}
          : {
              'count': 18,
              'average': 4.2,
              'stars': [9, 5, 3, 0, 1],
              'notes': [
                {
                  'stars': 5,
                  'message': 'I love commenting on the same page as my friends',
                  'version': '1.0.0+2',
                  'at': '2026-12-28T10:00:00Z',
                },
                {
                  'stars': 3,
                  'message': 'It takes long to open a big book',
                  'version': '1.0.0+1',
                  'at': '2026-12-21T10:00:00Z',
                },
              ],
            },
      'versions': [
        if (!empty) ...[
          {'version': '1.0.0+2', 'phones': 29, 'broke': 0},
          {'version': '1.0.0+1', 'phones': 7, 'broke': 2},
        ],
      ],
      'phones_week': empty ? 0 : 36,
      'phones_broke_week': empty ? 0 : 2,
      'errors': [
        if (!empty) ...[
          {
            'uncaught': true,
            'message': 'RangeError (index): Invalid value: Not in range 0..3: 4',
            'stack': '#0  _ClubBookTab.build (package:deer_bookclub_app/'
                'widgets/club_page/club_book_tab.dart:120)',
            'version': '1.0.0+1',
            'platforms': ['android'],
            'times': 3,
            'phones': 2,
            'last_seen': '2026-12-29T10:00:00Z',
          },
          {
            'uncaught': false,
            'message': 'SAVE RATING ERROR: PostgrestException(message: '
                'permission denied for table book_ratings, code: 42501)',
            'stack': null,
            'version': '1.0.0+1',
            'platforms': ['android', 'ios'],
            'times': 1,
            'phones': 1,
            'last_seen': '2026-12-28T10:00:00Z',
          },
        ],
      ],
    };

void main() {
  late FakeBackend api;

  setUpAll(() async {
    await FakeBackend.start();
    PackageInfo.setMockInitialValues(
        appName: 'Deer',
        packageName: 'p',
        version: '1.0.0',
        buildNumber: '7',
        buildSignature: '');
    GoogleFonts.breeSerif();
    for (final w in [400, 500, 600, 700]) {
      GoogleFonts.figtree(fontWeight: FontWeight(w));
    }
    await GoogleFonts.pendingFonts();
  });

  setUp(() async => api = await FakeBackend.start());

  group('error text', () {
    String clean(String s) => AppUsage.clean(s);

    test('says nothing about who or what', () {
      expect(clean('LOGIN ERROR: no account for nora.b@mail.com'),
          'LOGIN ERROR: no account for <email>');
      expect(
          clean('OPEN ERROR: FileSystemException: Cannot open file, path = '
              '\'/data/user/0/app/My Secret Book.epub\' (OS Error: x)'),
          'OPEN ERROR: FileSystemException: Cannot open file, path = '
          '\'<file>\' (OS Error: x)');
      expect(clean('ERROR: https://x.supabase.co/a/b?token=abc failed'),
          'ERROR: <link> failed');
      expect(
          clean('SAVE ERROR: PostgrestException(message: duplicate key, code: '
              '23505, details: Key (username)=(nora) already exists., hint: null)'),
          'SAVE ERROR: PostgrestException(message: duplicate key, code: '
          '23505, details: <hidden>, hint: null)');
      expect(clean('X ERROR: user 0a1b2c3d-0000-1111-2222-333344445555 gone'),
          'X ERROR: user <id> gone');
      expect(clean('FormatException: Unexpected character\nDear diary\n^'),
          'FormatException: Unexpected character');
    });

    test('is never too long for the database', () {
      expect(clean('ab ' * 500).length, 300);
    });
  });

  testWidgets('counts one opening, and sends each error once', (t) async {
    final usage = AppUsage.instance;
    await t.runAsync(() async {
      usage.report('FIRST ERROR: before the app was ready');
      await usage.start();
      await Future.delayed(const Duration(milliseconds: 100));
      usage.report('SAVE ERROR: broken');
      usage.report('SAVE ERROR: broken');
      usage.report('LOAD ERROR: SocketException: Failed host lookup');
      usage.report(StateError('bad'),
          stack: StackTrace.current, caught: false);
      await Future.delayed(const Duration(milliseconds: 100));
    });
    final opened = api.bodies('POST', 'app_opened').toList();
    expect(opened, hasLength(1));
    expect(opened.single['p_version'], '1.0.0+7');
    expect(opened.single['p_install'], hasLength(36));

    final errors = api.bodies('POST', 'app_error').toList();
    expect(errors.map((e) => e['p_message']), [
      'FIRST ERROR: before the app was ready',
      'SAVE ERROR: broken',
      'Bad state: bad',
    ]);
    expect(errors.last['p_kind'], 'uncaught');
    expect(errors.last['p_stack'], contains('app_usage_test'));

    // a quick look at another app is not a new opening
    await t.runAsync(() async {
      usage.didChangeAppLifecycleState(AppLifecycleState.paused);
      usage.didChangeAppLifecycleState(AppLifecycleState.resumed);
      await Future.delayed(const Duration(milliseconds: 50));
    });
    expect(api.bodies('POST', 'app_opened'), hasLength(1));
  });

  testWidgets('finds errors on its own', (t) async {
    final printLine = debugPrint;
    final showError = FlutterError.onError;
    final onError = PlatformDispatcher.instance.onError;
    FlutterError.onError = (_) {};
    try {
      AppUsage.instance.watchErrors(always: true);
      debugPrint('LOAD SHELF ERROR: from a catch block');
      debugPrint('PROFILE CACHE SAVED: not an error');
      FlutterError.reportError(
          FlutterErrorDetails(exception: StateError('while drawing')));
      FlutterError.reportError(FlutterErrorDetails(
          exception: StateError('no picture'),
          library: 'image resource service'));
      PlatformDispatcher.instance
          .onError!(StateError('nobody caught this'), StackTrace.current);
    } finally {
      debugPrint = printLine;
      FlutterError.onError = showError;
      PlatformDispatcher.instance.onError = onError;
    }
    await t.runAsync(() => Future.delayed(const Duration(milliseconds: 100)));
    expect(
        api
            .bodies('POST', 'app_error')
            .map((e) => '${e['p_kind']}: ${e['p_message']}'),
        [
          'caught: LOAD SHELF ERROR: from a catch block',
          'uncaught: Bad state: while drawing',
          'uncaught: Bad state: nobody caught this',
        ]);
  });

  Future<void> settle(WidgetTester t) async {
    for (var i = 0; i < 4; i++) {
      await t.runAsync(() => Future.delayed(const Duration(milliseconds: 20)));
      await t.pump(const Duration(milliseconds: 300));
    }
  }

  Future<void> show(WidgetTester t, Widget page, {bool dark = false}) async {
    t.view.physicalSize = const Size(390 * 2, 844 * 2);
    t.view.devicePixelRatio = 2;
    addTearDown(t.view.reset);
    await t.pumpWidget(MaterialApp(
      debugShowCheckedModeBanner: false,
      theme: dark ? AppTheme.dark : AppTheme.light,
      home: page,
    ));
    await settle(t);
  }

  testWidgets('the stats page', (t) async {
    api.answers['app_stats'] = stats();
    await show(t, const AppStatsPage());
    expect(find.text('58'), findsOneWidget);
    expect(find.textContaining('5 more than the 7 days before'), findsOneWidget);
    expect(find.text('4.2'), findsOneWidget);
    expect(find.text('29 phones, 0 broke'), findsOneWidget);
    expect(find.text('26 of 40'), findsOneWidget);
    expect(find.text('65%'), findsOneWidget);
    expect(find.text('Nobody joined that long ago yet'), findsOneWidget);
    expect(find.text('Today: 14 people'), findsOneWidget);

    final chart = t.getRect(find.byType(DailyPeopleChart));
    await t.tapAt(Offset(chart.left + 3, chart.center.dy));
    await t.pump();
    expect(find.text('1 Dec: 15 people'), findsOneWidget);

    final row = find.textContaining('RangeError');
    await t.ensureVisible(row);
    await t.pumpAndSettle();
    expect(find.textContaining('Broke 3 times on 2 phones'), findsOneWidget);
    await t.tap(row);
    await t.pumpAndSettle();
    expect(find.textContaining('club_book_tab.dart:120'), findsOneWidget);
    expect(find.text('Copy to send to Claude'), findsOneWidget);
  });

  testWidgets('the stats page before anyone came', (t) async {
    api.answers['app_stats'] = stats(empty: true);
    await show(t, const AppStatsPage());
    expect(find.text('No answers yet.'), findsOneWidget);
    expect(find.text('No new phones yet'), findsOneWidget);
    expect(find.text('No errors. Everything is working.'), findsOneWidget);
    expect(t.takeException(), isNull);
  });

  testWidgets('someone who may not see it', (t) async {
    api.answers['app_stats'] =
        http.Response('{"message":"not allowed"}', 400);
    await show(t, const AppStatsPage());
    expect(find.text('Couldn\'t load the stats'), findsOneWidget);
  });

  group('the question on the home page', () {
    final page = Scaffold(body: Column(children: const [AppFeedbackCard()]));
    final question = find.text('How do you like Deer Bookclub?');

    testWidgets('is not there when it is not time', (t) async {
      api.answers['should_ask_feedback'] = false;
      await show(t, page);
      expect(question, findsNothing);
    });

    testWidgets('sends stars and words, then goes away', (t) async {
      SharedPreferences.setMockInitialValues({});
      api.answers['should_ask_feedback'] = true;
      await show(t, page);
      await t.tap(find.byTooltip('4 stars'));
      await t.pumpAndSettle();
      await t.enterText(find.byType(TextFormField), 'More themes please');
      api.answers['send_app_feedback'] =
          http.Response('{"message":"down"}', 500);
      await t.tap(find.text('Send'));
      await settle(t);
      expect(find.textContaining('Couldn\'t send that'), findsOneWidget);

      api.answers.remove('send_app_feedback');
      await t.tap(find.text('Send'));
      await settle(t);
      final sent = api.bodies('POST', 'send_app_feedback').last;
      expect(sent['p_stars'], 4);
      expect(sent['p_message'], 'More themes please');
      expect(question, findsNothing);

      // and it stays away, without asking the server again
      await t.pumpWidget(const SizedBox());
      await show(t, page);
      expect(question, findsNothing);
    });

    testWidgets('can be closed', (t) async {
      SharedPreferences.setMockInitialValues({});
      api.answers['should_ask_feedback'] = true;
      await show(t, page);
      await t.tap(find.byTooltip('Close'));
      await settle(t);
      expect(question, findsNothing);
      expect(api.bodies('POST', 'send_app_feedback'), isEmpty);
    });
  });

  testWidgets('only the owner has the row in settings', (t) async {
    api.answers['GET profiles'] = [
      {'id': myId, 'username': 'reader', 'interests': <String>[]}
    ];
    api.answers['is_app_admin'] = false;
    await show(t, const AccountSettingsPage());
    expect(find.text('App stats'), findsNothing);

    await t.pumpWidget(const SizedBox());
    api.answers['is_app_admin'] = true;
    await show(t, const AccountSettingsPage());
    expect(find.text('App stats'), findsOneWidget);
  });

  // flutter test --dart-define=SHOTS=/some/folder test/app_usage_test.dart
  const shots = String.fromEnvironment('SHOTS');
  for (final dark in [false, true]) {
    testWidgets('picture, dark: $dark', (t) async {
      api.answers['app_stats'] = stats();
      await show(t, const AppStatsPage(), dark: dark);
      // icons are empty squares in tests until their font is loaded
      await t.runAsync(() async {
        final icons = File('${File(Platform.resolvedExecutable).parent.parent.parent.parent.path}'
            '/artifacts/material_fonts/MaterialIcons-Regular.otf');
        await (FontLoader('MaterialIcons')
              ..addFont(icons.readAsBytes().then((b) => b.buffer.asByteData())))
            .load();
      });
      t.view.physicalSize = const Size(390 * 2, 3150 * 2);
      await t.pumpAndSettle();
      await expectLater(find.byType(MaterialApp),
          matchesGoldenFile('$shots/stats-${dark ? 'dark' : 'light'}.png'));

      api.answers['should_ask_feedback'] = true;
      SharedPreferences.setMockInitialValues({});
      await t.pumpWidget(const SizedBox());
      await show(
          t,
          Builder(
              builder: (context) => Scaffold(
                  backgroundColor: context.colors.page,
                  body: const Padding(
                      padding: EdgeInsets.fromLTRB(24, 60, 24, 0),
                      child: Column(children: [AppFeedbackCard()])))),
          dark: dark);
      await t.tap(find.byTooltip('4 stars'));
      await t.pumpAndSettle();
      await expectLater(find.byType(MaterialApp),
          matchesGoldenFile('$shots/ask-${dark ? 'dark' : 'light'}.png'));
    }, skip: shots.isEmpty || !Directory(shots).existsSync());
  }
}
