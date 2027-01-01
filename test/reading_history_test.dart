import 'package:deer_bookclub_app/screens/epub/reader/history/history_list.dart';
import 'package:deer_bookclub_app/screens/epub/reader/history/history_models.dart';
import 'package:deer_bookclub_app/screens/epub/reader/history/moved_bar.dart';
import 'package:deer_bookclub_app/screens/epub/reader/widgets/looking_card.dart';
import 'package:deer_bookclub_app/services/reading_time_service.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;

import 'support/club_page.dart';
import 'support/reader.dart';

/// 100 pages of 1% each.
class _Hundred implements HistoryPages {
  @override
  int get count => 100;
  @override
  int endingAt(double part) => ((part * 100).round() - 1).clamp(0, 99);
  @override
  int startingAt(double part) => (part * 100).round().clamp(0, 99);
  @override
  double partOf(int page) => (page + 1) / 100;
}

HistoryEntry _read(
  int day,
  double from,
  double to, {
  double? reached,
  int hour = 9,
  int minutes = 20,
}) => HistoryEntry(
  day: DateTime(2026, 12, day),
  ended: DateTime(2026, 12, day, hour, minutes),
  seconds: minutes * 60,
  from: from,
  to: to,
  reached: reached,
);

HistoryEntry _move(int day, double to, {int hour = 10}) => HistoryEntry(
  day: DateTime(2026, 12, day),
  ended: DateTime(2026, 12, day, hour),
  seconds: 1,
  reached: to,
  jumped: true,
);

BookHistory _of(List<HistoryEntry> entries, {DateTime? finished}) =>
    BookHistory.of(
      HistoryData(entries: entries, finishedAt: finished),
      _Hundred(),
    );

String _say(HistoryRow r) =>
    '${r.kind.name} ${r.first + 1}-${r.last + 1} ${(r.part * 100).round()}%'
    '${r.finished ? ' finished' : ''}${r.timed ? ' timed' : ''}';

Map<String, dynamic> _session(
  int daysAgo,
  double from,
  double to, {
  double? reached,
  int minutes = 25,
  bool jumped = false,
  int hoursAgo = 2,
}) {
  final at = DateTime.now().subtract(Duration(days: daysAgo, hours: hoursAgo));
  final day = DateTime.now().subtract(Duration(days: daysAgo));
  return {
    'day': day.toIso8601String().substring(0, 10),
    'ended_at': at.toUtc().toIso8601String(),
    'seconds': jumped ? 1 : minutes * 60,
    'from_progress': from,
    'to_progress': to,
    'reached': reached,
    'jumped': jumped,
  };
}

/// Answers like the database: what was asked for is what is there after.
void _club({
  List<Map<String, dynamic>>? sessions,
  String? finishedAt,
  bool open = true,
  double progress = 0.4,
}) {
  ReadingTimeService.resetQueue();
  api.answers
    ..['GET bookclub_book_progress'] = [
      {'progress': progress},
    ]
    ..['my_reading_history'] = {
      'open': open,
      'finished_at': finishedAt,
      'sessions':
          sessions ??
          [
            _session(6, 0, 0.05, minutes: 9),
            _session(4, 0.05, 0.14, minutes: 38),
            _session(3, 0.14, 0.24, minutes: 75),
            _session(2, 0.24, 0.31),
            _session(1, 0.31, 0.36, reached: 0.36),
          ],
    }
    ..['PATCH bookclub_book_progress'] = ((dynamic body) => [
      {'progress': open ? body['progress'] : progress},
    ]);
}

Future<void> _openTab(WidgetTester t) async {
  final size = t.view.physicalSize / 2;
  await t.tapAt(Offset(size.width / 2, size.height / 2));
  await settle(t, times: 10);
  await t.tap(find.byIcon(Icons.menu_book_rounded).first);
  await settle(t, times: 10);
  await t.tap(find.text('History'));
  await settle(t, times: 15);
}

void main() {
  group('the days', () {
    test('sessions of one day are one line, the newest day first', () {
      final h = _of([
        _read(20, 0, 0.05),
        _read(21, 0.05, 0.08, hour: 8),
        _read(21, 0.08, 0.12, hour: 22),
      ]);
      expect(h.rows.map(_say), ['read 6-13 13%', 'read 1-6 6%']);
      expect((h.days, h.seconds, h.pagesADay), (2, 3600, 6));
    });

    test('the saved progress wins over pages turned back and forth', () {
      final h = _of([_read(20, 0.10, 0.20, reached: 0.14)]);
      expect(h.rows.map(_say), ['read 11-14 14%']);
    });

    test('reading an old part again keeps the progress', () {
      final h = _of([
        _read(20, 0, 0.5, reached: 0.5),
        _read(21, 0.1, 0.12, reached: 0.5),
      ]);
      expect(h.rows.first.part, 0.5);
      expect(_say(h.rows.first), 'read 11-13 50%');
    });

    test('a jump to the end splits the day', () {
      final h = _of([_read(20, 0.3, 0.37, reached: 0.38), _move(20, 1)]);
      expect(h.rows.map(_say), [
        'jumped 100-100 100% finished timed',
        'read 31-38 38% timed',
      ]);
    });

    test('going back keeps the line from before', () {
      final h = _of([
        _read(20, 0.3, 0.37, reached: 0.38),
        _move(20, 0.2),
        _read(20, 0.19, 0.25, reached: 0.26, hour: 12),
      ]);
      expect(h.rows.map(_say), [
        'read 20-26 26% timed',
        'wentBack 20-20 20% timed',
        'read 31-38 38% timed',
      ]);
    });

    test('an older accidental finish gets its own line', () {
      final h = _of([
        _read(20, 0.3, 0.37),
      ], finished: DateTime(2026, 12, 20, 9, 18));
      expect(h.rows.map(_say), [
        'jumped 100-100 100% finished timed',
        'read 31-38 38% timed',
      ]);
    });

    test('an older real finish belongs to its day', () {
      final h = _of([
        _read(20, 0.8, 0.99),
      ], finished: DateTime(2026, 12, 20, 9, 18));
      expect(h.rows.map(_say), ['read 81-100 100% finished']);
    });

    test('words', () {
      final now = DateTime(2027, 1, 1, 8);
      expect(historyDay(DateTime(2027), now), 'Today');
      expect(historyDay(DateTime(2026, 12, 31), now), 'Thu 31 Dec');
      expect(historyDay(DateTime(2025, 12, 31), now), 'Wed 31 Dec 2025');
      expect(historyTime(20), '1 min');
      expect(historyTime(13620), '3h 47m');
      expect(historyTime(7200), '2h');
    });
  });

  test('the clock says where I got to, and moves are marked', () {
    var now = DateTime(2027);
    final clock = ReadingClock(bookId: 'b', now: () => now);
    expect(clock.soFar(reached: 0.1), isNull);
    clock.seen(at: 0.1);
    now = now.add(const Duration(minutes: 1));
    expect(clock.soFar(reached: 0.2)!['reached'], 0.2);
    now = now.add(const Duration(minutes: 1));
    final s = clock.stop(reached: 0.3)!;
    expect((s['seconds'], s['reached']), (120, 0.3));
    expect(clock.moved(from: 0.3, reached: 1)['jumped'], isTrue);
  });

  group('in the book', () {
    loadReaderFonts();

    for (final dark in [true, false]) {
      readerTest('going back to a day, and undo', dark: dark, before: _club, (
        t,
      ) async {
        final start = readerPage(t);
        await _openTab(t);
        expect(find.text('days read'), findsOneWidget);
        expect(find.text('Only you can see this.'), findsOneWidget);
        await shot(t, 'history-${dark ? 'dark' : 'light'}');

        await t.tap(find.textContaining('· 25 min').last);
        await settle(t, times: 10);
        await shot(t, 'history-sheet-${dark ? 'dark' : 'light'}');
        api.calls.clear();
        await t.tap(find.textContaining('Go back to page').last);
        await settle(t, times: 15);
        final sent = api.bodies('PATCH', 'bookclub_book_progress').single;
        expect(sent['progress'], closeTo(0.32, 0.03));
        expect(sent['finished_at'], isNull);
        expect(find.byType(HistoryList), findsNothing);
        expect(readerPage(t), lessThan(start));
        expect(find.byType(MovedBar), findsOneWidget);
        await shot(t, 'history-back-${dark ? 'dark' : 'light'}');

        await t.tap(find.text('Undo'));
        await settle(t, times: 15);
        expect(readerPage(t), start);
        expect(find.byType(MovedBar), findsNothing);
        final again = api.bodies('PATCH', 'bookclub_book_progress').last;
        expect(again['progress'], closeTo(0.4, 0.05));
        // undone, so it isn't in the history
        await t.pump(const Duration(seconds: 10));
        expect(
          api
              .bodies('POST', 'log_reading_sessions')
              .expand((b) => b['p_sessions'] as List)
              .where((s) => s['jumped'] == true),
          isEmpty,
        );
      });
    }

    readerTest(
      'an accidental finish can be undone',
      before: () => _club(
        progress: 1,
        finishedAt: DateTime.now()
            .subtract(const Duration(minutes: 30))
            .toUtc()
            .toIso8601String(),
        sessions: [
          _session(1, 0.2, 0.3, reached: 0.31),
          _session(0, 0.3, 0.38, reached: 0.39, hoursAgo: 0),
          _session(0, 0.39, 0.39, reached: 1, jumped: true, hoursAgo: 0),
        ],
      ),
      (t) async {
        await _openTab(t);
        expect(find.text('Marked as finished'), findsOneWidget);
        await shot(t, 'history-finished');
        await t.tap(find.textContaining('· 25 min').first);
        await settle(t, times: 10);
        expect(find.textContaining('count as finished'), findsOneWidget);
        await shot(t, 'history-finished-sheet');
        await t.tap(find.textContaining('Go back to page').last);
        await settle(t, times: 15);
        final sent = api.bodies('PATCH', 'bookclub_book_progress').single;
        expect(sent['progress'], lessThan(0.5));
        expect(sent.containsKey('finished_at'), isTrue);
        expect(sent['finished_at'], isNull);
        // stays back: nothing sends the old progress again
        await t.pump(const Duration(seconds: 12));
        await settle(t);
        for (final b in api.bodies('POST', 'bookclub_book_progress')) {
          expect(b['progress'], lessThan(0.5));
        }
        final moved = api
            .bodies('POST', 'log_reading_sessions')
            .expand((b) => b['p_sessions'] as List)
            .where((s) => s['jumped'] == true);
        expect(moved.single['reached'], lessThan(0.5));
      },
    );

    readerTest('just looking keeps the place', before: _club, (t) async {
      final start = readerPage(t);
      await _openTab(t);
      await t.tap(find.textContaining('· 25 min').last);
      await settle(t, times: 10);
      await t.tap(find.text('Just look at the page'));
      await settle(t, times: 15);
      expect(api.bodies('PATCH', 'bookclub_book_progress'), isEmpty);
      expect(readerPage(t), lessThan(start));
      await t.tap(find.text('Back to page ${start + 1}'));
      await settle(t, times: 10);
      expect(readerPage(t), start);
      expect(find.byType(LookingCard), findsNothing);
    });

    readerTest(
      'a book the club finished only lets me look',
      before: () => _club(open: false),
      (t) async {
        await _openTab(t);
        await t.tap(find.textContaining('· 25 min').last);
        await settle(t, times: 10);
        expect(find.textContaining('Go back to page'), findsNothing);
        expect(find.textContaining('Your club finished'), findsOneWidget);
      },
    );

    readerTest(
      'offline: nothing moves, and the tab can try again',
      before: () {
        _club();
        api.answers['PATCH bookclub_book_progress'] = http.Response('no', 500);
      },
      (t) async {
        final start = readerPage(t);
        final good = api.answers['my_reading_history'];
        api.answers['my_reading_history'] = http.Response('no', 500);
        await _openTab(t);
        api.answers['my_reading_history'] = good;
        await t.tap(find.text('Try again'));
        await settle(t, times: 15);
        await t.tap(find.textContaining('· 25 min').last);
        await settle(t, times: 10);
        await t.tap(find.textContaining('Go back to page').last);
        await settle(t, times: 15);
        expect(find.textContaining('couldn’t move'), findsOneWidget);
        expect(readerPage(t), start);
      },
    );

    readerTest(
      'fits a small phone with large letters',
      size: const Size(320, 568),
      before: _club,
      (t) async {
        t.platformDispatcher.textScaleFactorTestValue = 1.6;
        addTearDown(t.platformDispatcher.clearTextScaleFactorTestValue);
        await settle(t, times: 20);
        await _openTab(t);
        await shot(t, 'history-small');
        await t.tap(find.textContaining('· 25 min').last);
        await settle(t, times: 10);
        await shot(t, 'history-small-sheet');
        expect(t.takeException(), isNull);
      },
    );
  });
}
