import 'dart:convert';

import 'package:deer_bookclub_app/models/year_end.dart';
import 'package:deer_bookclub_app/screens/Account/year_end_anytime_page.dart';
import 'package:deer_bookclub_app/screens/year_end/ballot_page.dart';
import 'package:deer_bookclub_app/screens/year_end/recap/recap_player.dart';
import 'package:deer_bookclub_app/screens/year_end/recap/recap_story.dart';
import 'package:deer_bookclub_app/screens/year_end/recap/sample_recap.dart';
import 'package:deer_bookclub_app/screens/year_end/setup_page.dart';
import 'package:deer_bookclub_app/screens/year_end/year_end_page.dart';
import 'package:deer_bookclub_app/services/reading_time_service.dart';
import 'package:deer_bookclub_app/widgets/buttons/gradient_button.dart';
import 'package:deer_bookclub_app/widgets/year_end/flip_book.dart';
import 'package:deer_bookclub_app/widgets/year_end/year_end_card.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'support/fake_backend.dart';

const clubId = '00000000-0000-0000-0000-0000000000c1';

/// What the `yearend_state` function answers.
Map<String, dynamic> state({
  Duration opens = const Duration(days: -1),
  Duration closes = const Duration(days: 2),
  Duration premiere = const Duration(days: 3),
  bool submitted = false,
  bool admin = false,
  bool closed = false,
  bool anytime = false,
  int books = 7,
  int questions = 2,
  Map<String, dynamic>? recap,
}) {
  final now = DateTime.now().toUtc();
  return {
    'club_id': clubId,
    'club_name': 'Moonlit Readers',
    'year': 2026,
    'now': now.toIso8601String(),
    'opens_at': now.add(opens).toIso8601String(),
    'closes_at': now.add(closes).toIso8601String(),
    'premiere_at': now.add(premiere).toIso8601String(),
    'submitted': submitted,
    'is_admin': admin,
    'closed': closed,
    'anytime': anytime,
    'books': [
      for (var i = 0; i < books; i++)
        {'id': 'b$i', 'title': 'Book $i', 'author': 'Writer $i'},
    ],
    'questions': [
      for (var i = 0; i < questions; i++)
        {
          'id': 'q$i',
          'key': 'k$i',
          'title': 'Question number $i',
          'enabled': true,
        },
    ],
    'members': [
      {'id': myId, 'name': 'reader', 'voted': submitted},
      {'id': 'u2', 'name': 'Layla', 'voted': false},
    ],
    'recap': recap,
  };
}

YearEndRound roundOf(Map<String, dynamic> j) => YearEndRound.fromJson(j);

Map<String, dynamic> recapBook(
  String id, [
  Map<String, dynamic> more = const {},
]) => {'id': id, 'title': 'Book $id', ...more};

List<RecapSlide> story({
  List<Map> books = const [],
  List<Map> members = const [],
  List<Map> questions = const [],
  Map<String, dynamic>? lastYear,
}) => buildStory(
  roundOf({
    ...state(),
    'members': [
      for (final id in ['a', 'b', 'c']) {'id': id, 'name': id.toUpperCase()},
    ],
    'recap': {'books': books, 'members': members, 'questions': questions},
    'last_year': lastYear,
  }),
);

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late FakeBackend api;
  setUp(() async {
    api = await FakeBackend.start();
    await (await SharedPreferences.getInstance()).clear();
  });

  // covers sway forever, so these tests move time by hand
  Future<void> settle(WidgetTester t, [int ms = 1600]) async {
    for (var i = 0; i < ms; i += 100) {
      await t.pump(const Duration(milliseconds: 100));
    }
  }

  Future<void> show(WidgetTester t, Widget page) async {
    t.view.physicalSize = const Size(360 * 3, 740 * 3);
    t.view.devicePixelRatio = 3;
    addTearDown(t.view.reset);
    await t.pumpWidget(MaterialApp(home: page));
    await settle(t);
  }

  Future<void> close(WidgetTester t) async {
    await t.pumpWidget(const SizedBox());
    await t.pump(const Duration(seconds: 60)); // the live channel hangs up
  }

  /// A cover without a picture shows the title too, so take the one under it.
  Future<void> tapBook(WidgetTester t, String title) async {
    await t.ensureVisible(find.text(title).last);
    await t.tap(find.text(title).last);
  }

  bool enabled(WidgetTester t, String label) => t
      .widget<GradientButton>(
        find.widgetWithText(GradientButton, label),
      )
      .enabled;

  group('the story', () {
    Iterable<BookSlide> awards(List<RecapSlide> s, String name) =>
        s.whereType<BookSlide>().where((x) => x.award == name);
    Iterable<PeopleSlide> prizes(List<RecapSlide> s, String name) =>
        s.whereType<PeopleSlide>().where((x) => x.award == name);

    test('an imported book with no data gives only the slides it can', () {
      final s = story(books: [recapBook('1')]);
      expect(s.map((x) => x.runtimeType), [
        OpeningSlide,
        ShelfSlide,
        FinaleSlide,
      ]);
    });

    test('nobody quit a book, so there is no DNF slide', () {
      Map<String, dynamic> done(int dnf) => {
        'tracked': true,
        'finished': 2,
        'dnf': dnf,
      };
      expect(
        awards(story(books: [recapBook('1', done(0))]), 'Most DNF\'d'),
        isEmpty,
      );
      expect(
        awards(story(books: [recapBook('1', done(1))]), 'Most DNF\'d'),
        hasLength(1),
      );
    });

    test('a tie shows everyone who tied', () {
      final s = story(
        books: [
          recapBook('1', {'comments': 5}),
          recapBook('2', {'comments': 5}),
          recapBook('3', {'comments': 2}),
        ],
      );
      final slide = awards(s, 'Most discussed').single;
      expect(slide.tie, isTrue);
      expect(slide.winners.map((b) => b.id), ['1', '2']);
      expect(slide.detail, '5 comments each');
    });

    test('an award everyone would win is left out', () {
      Map m(String id, int streak) => {'id': id, 'streak': streak};
      expect(
        prizes(story(members: [m('a', 4), m('b', 4)]), 'Longest Streak'),
        isEmpty,
      );
      final s = story(members: [m('a', 4), m('b', 4), m('c', 2)]);
      expect(prizes(s, 'Longest Streak').single.winners.map((w) => w.name), [
        'A',
        'B',
      ]);
    });

    test('longest and shortest need two different books', () {
      List<RecapSlide> of(List<int> pages) => story(
        books: [
          for (final (i, p) in pages.indexed) recapBook('$i', {'pages': p}),
        ],
      );
      expect(of([300]).whereType<VersusSlide>(), isEmpty);
      expect(of([300, 300]).whereType<VersusSlide>(), isEmpty);
      final v = of([300, 90, 120]).whereType<VersusSlide>().single;
      expect((v.left.single.id, v.right.single.id), ('0', '1'));
    });

    test('votes: a tie, a clear winner, and a question everyone skipped', () {
      Map q(String title, Map votes) => {'title': title, 'votes': votes};
      final s = story(
        books: [recapBook('1'), recapBook('2')],
        questions: [
          q('Tie', {'1': 2, '2': 2}),
          q('Saddest book ever', {'1': 1, '2': 3}),
          q('Skipped', {}),
        ],
      ).whereType<BookSlide>().toList();
      expect(s.map((x) => x.award), ['Tie', 'Saddest book ever']);
      expect(s[0].tie, isTrue);
      expect(s[1].winners.single.id, '2');
      expect(s[1].detail, '3 of 4 votes');
      expect(s[1].runnersUp.single.$2, 1);
    });

    test('last year is compared only when there was one', () {
      final books = [recapBook('1'), recapBook('2')];
      String? versus(Map<String, dynamic>? last) => story(
        books: books,
        lastYear: last,
      ).whereType<ShelfSlide>().single.versus;
      expect(versus(null), isNull);
      expect(
        versus({
          'books': [recapBook('9')],
        }),
        '1 more than 2025',
      );
      expect(
        versus({
          'books': [for (var i = 0; i < 5; i++) recapBook('x$i')],
        }),
        '3 fewer than 2025',
      );
    });

    test('someone who left the club still has a name', () {
      final s = story(
        members: [
          {'id': 'gone', 'comments': 9},
          {'id': 'a', 'comments': 1},
        ],
      );
      expect(
        prizes(s, 'Professional Yapper').single.winners.single.name,
        'A former member',
      );
    });
  });

  group('reading time', () {
    late DateTime now;
    void wait(int seconds) => now = now.add(Duration(seconds: seconds));
    setUp(() => now = DateTime(2026, 12, 27, 20));

    test('counts page turns, and a phone left open stops counting', () {
      final clock = ReadingClock(bookId: 'b', now: () => now);
      clock.seen(at: 0.1);
      wait(60);
      clock.seen(at: 0.12, gained: 0.02);
      wait(3600); // fell asleep: only 3 minutes count
      final s = clock.stop()!;
      expect(s['seconds'], 60 + 180);
      expect(s['from_progress'], 0.1);
      expect(s['to_progress'], closeTo(0.12, 1e-9));
    });

    test('opening a book by accident is not reading', () {
      final clock = ReadingClock(now: () => now)..seen(at: 0);
      wait(3);
      expect(clock.stop(), isNull);
      expect(clock.stop(), isNull); // closing twice adds nothing
    });

    test('waits on the phone until the server has it', () async {
      final session = {'id': 's1', 'seconds': 60};
      api.answers['log_reading_sessions'] = (_) => throw Exception('offline');
      await ReadingTimeService.add(session);
      api.calls.clear();
      api.answers['log_reading_sessions'] = null;
      await ReadingTimeService.flush();
      final sent = api.bodies('POST', 'log_reading_sessions').single as Map;
      expect(sent['p_sessions'], [session]);
      await ReadingTimeService.flush();
      expect(api.bodies('POST', 'log_reading_sessions'), hasLength(1));
    });
  });

  test('a round moves through its phases', () {
    YearEndPhase phase(
      int opens,
      int closes,
      int premiere, {
      bool submitted = false,
    }) => roundOf(
      state(
        opens: Duration(hours: opens),
        closes: Duration(hours: closes),
        premiere: Duration(hours: premiere),
        submitted: submitted,
      ),
    ).phase;
    expect(phase(1, 2, 3), YearEndPhase.soon);
    expect(phase(-1, 2, 3), YearEndPhase.open);
    expect(phase(-1, 2, 3, submitted: true), YearEndPhase.voted);
    expect(phase(-3, -1, 3), YearEndPhase.counting);
    expect(phase(-3, -2, -1), YearEndPhase.live);
    expect(phase(-9, -8, -7), YearEndPhase.replay);
  });

  group('the card', () {
    testWidgets('takes no room without books or without a round', (t) async {
      for (final answer in [null, state(books: 0)]) {
        api.answers['yearend_state'] = answer;
        await show(t, const Scaffold(body: YearEndCards(clubId: clubId)));
        expect(find.byType(YearEndCard), findsNothing);
        await close(t);
      }
    });

    testWidgets('opens the lobby', (t) async {
      api.answers['yearend_state'] = state();
      await show(t, const Scaffold(body: YearEndCards(clubId: clubId)));
      await t.tap(find.byType(YearEndCard));
      await settle(t);
      expect(find.byType(YearEndPage), findsOneWidget);
      expect(find.text('Start voting'), findsOneWidget);
      await close(t);
    });
  });

  group('voting', () {
    testWidgets('pick, skip, review, submit', (t) async {
      api.answers['yearend_state'] = state();
      await show(t, const YearEndPage(clubId: clubId));
      await t.tap(find.text('Start voting'));
      await settle(t);

      expect(find.text('QUESTION 1 OF 2'), findsOneWidget);
      expect(enabled(t, 'Next'), isFalse);
      await tapBook(t, 'Book 1');
      await settle(t, 2400); // the page turns by itself
      expect(find.text('QUESTION 2 OF 2'), findsOneWidget);
      await t.tap(find.text('Skip'));
      await settle(t);
      expect(find.text('Review your answers'), findsOneWidget);
      expect(find.text('Book 1'), findsWidgets);
      expect(find.text('Skipped'), findsOneWidget);

      await t.tap(find.text('Submit vote'));
      await settle(t);
      api.answers['yearend_state'] = state(submitted: true);
      await t.tap(find.text('Submit'));
      await settle(t);
      expect(api.bodies('POST', 'yearend_submit').single, {
        'p_club': clubId,
        'p_votes': {'q0': 'b1'},
      });
      expect(find.text('Your vote is in!'), findsOneWidget);
      await close(t);
    });

    testWidgets('a search finds the books that are not on the page', (t) async {
      await show(t, BallotPage(round: roundOf(state(books: 9))));
      expect(find.text('Book 8'), findsNothing);
      await t.ensureVisible(find.text('Search all 9 books'));
      await t.tap(find.text('Search all 9 books'));
      await settle(t);
      await t.enterText(find.byType(TextField), 'writer 8');
      await settle(t);
      await tapBook(t, 'Book 8');
      await t.pump();
      await t.tap(find.text('Use selected book'));
      await settle(t, 2400);
      expect(find.text('QUESTION 2 OF 2'), findsOneWidget);
      await close(t);
    });

    testWidgets('picks are still there after leaving', (t) async {
      final round = roundOf(state());
      await show(t, BallotPage(round: round));
      await tapBook(t, 'Book 2');
      await settle(t, 300);
      await close(t);
      await show(t, BallotPage(round: round));
      expect(enabled(t, 'Next'), isTrue);
      await close(t);
    });
  });

  group('setup', () {
    testWidgets('adds the club\'s own question', (t) async {
      api.answers['yearend_state'] = state(admin: true);
      await show(t, YearEndSetupPage(round: roundOf(state(admin: true))));
      await t.ensureVisible(find.text('Add your own question'));
      await t.tap(find.text('Add your own question'));
      await settle(t);
      await t.enterText(find.byType(TextField), 'Saddest book ever');
      await t.pump();
      await t.tap(find.text('Add question'));
      await settle(t);
      await t.tap(find.text('Save setup'));
      await settle(t);
      final body = api.bodies('POST', 'yearend_save_setup').single as Map;
      expect(jsonEncode(body['p_questions']), contains('Saddest book ever'));
      expect(body['p_opens'], isNull); // the schedule wasn't touched
      await close(t);
    });

    testWidgets('questions lock once someone voted', (t) async {
      await show(
        t,
        YearEndSetupPage(round: roundOf(state(admin: true, submitted: true))),
      );
      expect(find.text('Add your own question'), findsNothing);
      expect(find.textContaining('questions are locked'), findsOneWidget);
      expect(t.widget<Switch>(find.byType(Switch).first).onChanged, isNull);
      await close(t);
    });
  });

  group('opening and closing by hand', () {
    Future<void> press(WidgetTester t, String label) async {
      await t.ensureVisible(find.text(label).last);
      await t.tap(find.text(label).last);
      await settle(t);
    }

    Map saved() => api.bodies('POST', 'yearend_save_setup').single as Map;
    Duration fromNow(Object? time) =>
        DateTime.parse(time as String).difference(DateTime.now());

    testWidgets('a finished recap: open voting again, or close it', (t) async {
      final s = api.answers['yearend_state'] = state(
        admin: true,
        anytime: true,
        opens: const Duration(days: -90),
        closes: const Duration(days: -60),
        premiere: const Duration(days: -59),
      );
      await show(t, YearEndSetupPage(round: roundOf(s)));
      await press(t, 'Open voting now');
      expect(saved()['p_opens'], isNull);
      expect(fromNow(saved()['p_closes']).inHours, 23);
      expect(fromNow(saved()['p_premiere']).inHours, 24);

      await press(t, 'Close the recap');
      expect(api.bodies('POST', 'yearend_close'), isEmpty); // asks first
      await press(t, 'Close and hide');
      expect(api.bodies('POST', 'yearend_close'), hasLength(1));
      await close(t);
    });

    testWidgets('voting that is open can be closed', (t) async {
      final s = api.answers['yearend_state'] = state(admin: true);
      await show(t, YearEndSetupPage(round: roundOf(s)));
      expect(find.text('Open voting now'), findsNothing);
      await press(t, 'Close voting now');
      await press(t, 'Close voting');
      expect(fromNow(saved()['p_closes']).isNegative, isTrue);
      expect(saved()['p_premiere'], isNull);
      await close(t);
    });

    testWidgets('the recap can open before voting ever did', (t) async {
      final s = api.answers['yearend_state'] = state(
        admin: true,
        opens: const Duration(days: 1),
      );
      await show(t, YearEndSetupPage(round: roundOf(s)));
      await press(t, 'Open the recap in 1 minute');
      await press(t, 'Open the recap');
      final times = [
        for (final k in ['p_opens', 'p_closes', 'p_premiere'])
          DateTime.parse(saved()[k] as String),
      ];
      expect(times[0].isBefore(times[1]), isTrue);
      expect(times[1].isBefore(times[2]), isTrue);
      await close(t);
    });

    testWidgets('a closed round has no card, and admins can open it', (
      t,
    ) async {
      final s = api.answers['yearend_state'] = state(
        admin: true,
        closed: true,
        closes: const Duration(minutes: -1),
      );
      await show(t, const Scaffold(body: YearEndCards(clubId: clubId)));
      expect(find.byType(YearEndCard), findsNothing);
      await close(t);
      await show(t, const YearEndPage(clubId: clubId));
      expect(find.text('Only admins see this'), findsOneWidget);
      await close(t);
      await show(t, YearEndSetupPage(round: roundOf(s)));
      expect(find.text('Open voting now'), findsOneWidget);
      expect(find.text('Open the recap in 1 minute'), findsOneWidget);
      expect(find.text('Close and hide from members'), findsNothing);
      await close(t);
    });

    testWidgets('with no round yet, the settings ask before opening one', (
      t,
    ) async {
      Object? now;
      api.answers['yearend_state'] = (_) => now;
      api.answers['yearend_restart'] = (_) {
        now = state(admin: true, anytime: true);
        return null;
      };
      await show(
        t,
        Builder(
          builder: (context) => TextButton(
            onPressed: () => openYearEndSetup(context, clubId),
            child: const Text('go'),
          ),
        ),
      );
      await press(t, 'go');
      await press(t, 'Cancel');
      expect(api.bodies('POST', 'yearend_restart'), isEmpty);
      await press(t, 'go');
      await press(t, 'Open voting');
      expect(api.bodies('POST', 'yearend_restart'), hasLength(1));
      expect(find.byType(YearEndSetupPage), findsOneWidget);
      await close(t);
    });

    testWidgets('the switch for the whole app is saved', (t) async {
      await show(t, const YearEndAnytimePage(on: true));
      await press(t, 'Only in December');
      await press(t, 'Save');
      expect(api.bodies('POST', 'set_yearend_anytime').single, {
        'p_on': false,
      });
      await close(t);
    });
  });

  testWidgets('the recap plays to the end on a small phone', (t) async {
    final round = sampleRound(roundOf(state()));
    final count = buildStory(round).length;
    await show(t, RecapPlayer(round: round, live: false));
    for (var i = 0; i < count; i++) {
      await t.tapAt(const Offset(300, 60 + 300));
      await settle(t);
    }
    expect(find.text('Share'), findsOneWidget);
    await t.tap(find.text('Watch again'));
    await settle(t);
    expect(find.text('Share'), findsNothing);
    await close(t);
  });

  testWidgets('the recap opens where I left it', (t) async {
    final s = api.answers['yearend_state'] = {
      ...state(
        closes: const Duration(days: -2),
        premiere: const Duration(days: -1),
      ),
      'recap': sampleRound(roundOf(state())).recap,
    };
    int page() => t.widget<FlipBook>(find.byType(FlipBook)).initialPage;
    Future<void> tap(String label) async {
      await t.tap(find.text(label));
      await settle(t);
    }

    await show(t, const YearEndPage(clubId: clubId));
    expect(find.text('Start from the beginning'), findsNothing);
    await tap('Watch the recap');
    for (var i = 0; i < 3; i++) {
      await t.tapAt(const Offset(300, 360));
      await settle(t);
    }
    final left = page();
    expect(left, greaterThan(1));
    await t.tap(find.byTooltip('Close'));
    await settle(t);

    // also after the app was closed
    await close(t);
    await show(t, const YearEndPage(clubId: clubId));
    await tap('Continue the recap');
    expect(page(), left);
    await t.tap(find.byTooltip('Close'));
    await settle(t);
    await tap('Start from the beginning');
    expect(page(), 0);
    await close(t);

    // a new premiere is a new recap
    s['premiere_at'] = DateTime.now()
        .toUtc()
        .subtract(const Duration(hours: 5))
        .toIso8601String();
    await show(t, const YearEndPage(clubId: clubId));
    expect(find.text('Watch the recap'), findsOneWidget);
    await close(t);
  });

  testWidgets('the recap turns its own pages', (t) async {
    await show(
      t,
      RecapPlayer(round: sampleRound(roundOf(state())), live: false),
    );
    expect(find.text('This year we finished'), findsNothing);
    await settle(t, 7500);
    expect(find.text('This year we finished'), findsOneWidget);
    await close(t);
  });
}
