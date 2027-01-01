import 'dart:math' as math;

/// One session as the database keeps it, or a moment when my place was moved
/// without reading ([jumped]). The parts are 0..1 of the book.
class HistoryEntry {
  final DateTime day; // the reader's own day, at midnight
  final DateTime ended;
  final int seconds;
  final double? from;
  final double? to;
  final double? reached; // my progress after it; older sessions have none
  final bool jumped;

  const HistoryEntry({
    required this.day,
    required this.ended,
    required this.seconds,
    this.from,
    this.to,
    this.reached,
    this.jumped = false,
  });

  factory HistoryEntry.read(Map<String, dynamic> r) {
    final ended = DateTime.parse(r['ended_at'] as String).toLocal();
    // a session that is still on the phone has no day yet
    final day = DateTime.tryParse(r['day'] as String? ?? '') ?? ended;
    return HistoryEntry(
      day: DateTime(day.year, day.month, day.day),
      ended: ended,
      seconds: (r['seconds'] as num).toInt(),
      from: (r['from_progress'] as num?)?.toDouble(),
      to: (r['to_progress'] as num?)?.toDouble(),
      reached: (r['reached'] as num?)?.toDouble(),
      jumped: r['jumped'] == true,
    );
  }

  DateTime get started => ended.subtract(Duration(seconds: seconds));

  HistoryEntry finishing() => HistoryEntry(
    day: day,
    ended: ended,
    seconds: seconds,
    from: from,
    to: to,
    reached: 1,
  );
}

/// What the database knows about my reading of one book.
class HistoryData {
  final List<HistoryEntry> entries;
  final DateTime? finishedAt;
  final bool open; // false once the club finished the book

  const HistoryData({required this.entries, this.finishedAt, this.open = true});

  factory HistoryData.read(Map<String, dynamic> r) => HistoryData(
    entries: [
      for (final s in r['sessions'] as List)
        HistoryEntry.read((s as Map).cast<String, dynamic>()),
    ],
    finishedAt: DateTime.tryParse(r['finished_at'] as String? ?? '')?.toLocal(),
    open: r['open'] == true,
  );
}

/// The pages of the book as this phone shows it now.
abstract class HistoryPages {
  int get count;

  /// The page that ends at this part of the book.
  int endingAt(double part);

  /// The page that begins there.
  int startingAt(double part);

  /// My progress once [page] is read.
  double partOf(int page);
}

enum HistoryKind { read, jumped, wentBack }

/// A line in the tab: a day, or a part of a day when my place was moved.
class HistoryRow {
  final HistoryKind kind;
  final DateTime day;
  final DateTime at;
  final int first, last; // the pages that were read
  final int seconds;
  final int page; // where I was after it
  final double part; // and my progress there
  final bool finished; // this is what finished the book
  final bool timed; // not the only one that day

  const HistoryRow({
    required this.kind,
    required this.day,
    required this.at,
    required this.first,
    required this.last,
    required this.seconds,
    required this.page,
    required this.part,
    required this.finished,
    this.timed = false,
  });

  HistoryRow withTime() => HistoryRow(
    kind: kind,
    day: day,
    at: at,
    first: first,
    last: last,
    seconds: seconds,
    page: page,
    part: part,
    finished: finished,
    timed: true,
  );
}

class BookHistory {
  final List<HistoryRow> rows; // the newest first
  final int days;
  final int seconds;
  final int pagesADay;
  final bool open;
  final DateTime? finishedAt;

  const BookHistory._({
    required this.rows,
    required this.days,
    required this.seconds,
    required this.pagesADay,
    required this.open,
    required this.finishedAt,
  });

  factory BookHistory.of(HistoryData data, HistoryPages pages) {
    final entries = _withFinish(data, pages)
      ..sort((a, b) => a.started.compareTo(b.started));

    final rows = <HistoryRow>[];
    var now = 0.0; // my progress so far
    for (final e in entries) {
      final known = e.reached;
      final reached = known ?? math.max(now, e.to ?? 0);
      final done = reached >= 0.999;
      var page = known != null || done
          ? pages.endingAt(reached)
          : pages.startingAt(reached);
      // a page that wasn't the last one when it was read can be it now
      if (!done) page = math.max(0, math.min(page, pages.count - 2));
      final part = done ? 1.0 : pages.partOf(page);

      if (e.jumped) {
        rows.add(
          HistoryRow(
            kind: reached < now ? HistoryKind.wentBack : HistoryKind.jumped,
            day: e.day,
            at: e.ended,
            first: page,
            last: page,
            seconds: 0,
            page: page,
            part: part,
            finished: done && now < 0.999,
          ),
        );
      } else {
        final from = pages.startingAt(e.from ?? 0);
        // turning back and forth counts pages twice, so never past my place
        final to = math.max(from, math.min(pages.startingAt(e.to ?? 0), page));
        final before = rows.lastOrNull;
        final same =
            before != null &&
            before.kind == HistoryKind.read &&
            before.day == e.day &&
            reached > now - 0.0001; // or I went back in between
        if (same) rows.removeLast();
        rows.add(
          HistoryRow(
            kind: HistoryKind.read,
            day: e.day,
            at: same ? before.at : e.started,
            first: same ? math.min(before.first, from) : from,
            last: same ? math.max(before.last, to) : to,
            seconds: e.seconds + (same ? before.seconds : 0),
            page: page,
            part: part,
            finished: done && now < 0.999 || same && before.finished,
          ),
        );
      }
      now = reached;
    }

    final read = entries.where((e) => !e.jumped);
    final days = {for (final e in read) e.day}.length;
    final gained = read.fold(
      0.0,
      (sum, e) => sum + math.max(0, (e.to ?? 0) - (e.from ?? e.to ?? 0)),
    );
    final perDay = <DateTime, int>{};
    for (final r in rows) {
      perDay[r.day] = (perDay[r.day] ?? 0) + 1;
    }
    return BookHistory._(
      rows: [
        for (final r in rows.reversed) perDay[r.day]! > 1 ? r.withTime() : r,
      ],
      days: days,
      seconds: read.fold(0, (sum, e) => sum + e.seconds),
      pagesADay: days == 0 ? 0 : (gained * pages.count / days).round(),
      open: data.open,
      finishedAt: data.finishedAt,
    );
  }

  /// Older sessions don't say that they finished the book, only the book
  /// itself does. Someone far from the end at that time jumped there.
  static List<HistoryEntry> _withFinish(HistoryData data, HistoryPages pages) {
    final entries = [...data.entries];
    final at = data.finishedAt;
    if (at == null || entries.any((e) => (e.reached ?? 0) >= 0.999)) {
      return entries;
    }
    const slack = Duration(minutes: 5); // pauses aren't counted in seconds
    final i = entries.indexWhere(
      (e) =>
          !e.jumped &&
          at.isAfter(e.started.subtract(slack)) &&
          at.isBefore(e.ended.add(slack)) &&
          pages.startingAt(e.to ?? 0) >= pages.count - 2,
    );
    if (i >= 0) {
      entries[i] = entries[i].finishing();
    } else {
      entries.add(
        HistoryEntry(
          day: DateTime(at.year, at.month, at.day),
          ended: at,
          seconds: 1,
          reached: 1,
          jumped: true,
        ),
      );
    }
    return entries;
  }
}

// ───────────── words ─────────────

const _weekdays = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];
const _months = [
  'Jan',
  'Feb',
  'Mar',
  'Apr',
  'May',
  'Jun',
  'Jul',
  'Aug',
  'Sep',
  'Oct',
  'Nov',
  'Dec',
];

/// "Today", "Thu 31 Dec", or "Thu 31 Dec 2026" once that is long ago.
String historyDay(DateTime day, DateTime now) {
  final ago = DateTime.utc(
    now.year,
    now.month,
    now.day,
  ).difference(DateTime.utc(day.year, day.month, day.day)).inDays;
  if (ago == 0) return 'Today';
  final year = ago > 300 ? ' ${day.year}' : '';
  return '${_weekdays[day.weekday - 1]} ${day.day} '
      '${_months[day.month - 1]}$year';
}

String historyTime(int seconds) {
  final minutes = (seconds / 60).round();
  if (minutes < 60) return '${math.max(1, minutes)} min';
  final rest = minutes % 60;
  return rest == 0 ? '${minutes ~/ 60}h' : '${minutes ~/ 60}h ${rest}m';
}
