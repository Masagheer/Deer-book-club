import 'dart:math' as math;

import 'package:deer_bookclub_app/models/year_end.dart';
import 'package:deer_bookclub_app/services/safety_service.dart';

/// Turns a saved recap into slides. Two rules live here and apply to every
/// stat, award and vote:
///   - a tie shows everyone who tied
///   - a slide with nothing to show is left out

class RecapBook {
  final YearEndBook book;
  final int? pages;
  final List<String> genres;
  final bool tracked; // read in the app, so we know who finished
  final int finished, dnf, unfinished, notStarted;
  final double? avgDays;
  final double? stars;
  final int ratings;
  final int starGap;
  final int comments;
  final List<Map> topComments;
  final Map? thread;

  RecapBook.fromJson(Map j)
    : book = YearEndBook.fromJson(j),
      pages = (j['pages'] as num?)?.toInt(),
      genres = ((j['genres'] as List?) ?? const []).cast<String>(),
      tracked = j['tracked'] == true,
      finished = _int(j['finished']),
      dnf = _int(j['dnf']),
      unfinished = _int(j['unfinished']),
      notStarted = _int(j['not_started']),
      avgDays = (j['avg_days'] as num?)?.toDouble(),
      stars = (j['stars'] as num?)?.toDouble(),
      ratings = _int(j['ratings']),
      starGap = _int(j['star_gap']),
      comments = _int(j['comments']),
      topComments = ((j['top_comments'] as List?) ?? const []).cast<Map>(),
      thread = j['thread'] as Map?;

  int get readers => finished + dnf + unfinished;
}

class RecapPerson {
  final YearEndMember member;
  final int finished, dnf, offered, pages, first, last, days, streak, seconds;
  final double timedPages, sitting;
  final int timedSeconds, comments, ratings;
  final double? stars;

  RecapPerson.fromJson(Map j, Map<String, YearEndMember> people)
    : member =
          people[j['id']] ??
          YearEndMember(id: j['id'] as String, name: 'A former member'),
      finished = _int(j['finished']),
      dnf = _int(j['dnf']),
      offered = _int(j['offered']),
      pages = _int(j['pages']),
      first = _int(j['first']),
      last = _int(j['last']),
      days = _int(j['days']),
      streak = _int(j['streak']),
      seconds = _int(j['seconds']),
      timedPages = ((j['timed_pages'] as num?) ?? 0).toDouble(),
      timedSeconds = _int(j['timed_seconds']),
      sitting = ((j['sitting'] as num?) ?? 0).toDouble(),
      comments = _int(j['comments']),
      ratings = _int(j['ratings']),
      stars = (j['stars'] as num?)?.toDouble();

  double? get pagesPerMinute =>
      timedSeconds < 60 ? null : timedPages / (timedSeconds / 60);
}

int _int(dynamic v) => (v as num?)?.toInt() ?? 0;

/// The year's totals, also worked out for last year to compare with.
class RecapTotals {
  final List<RecapBook> books;
  final List<RecapPerson> people;
  RecapTotals(this.books, this.people);

  factory RecapTotals.fromJson(Map j, Map<String, YearEndMember> people) =>
      RecapTotals(
        [
          for (final b in (j['books'] as List?) ?? const [])
            RecapBook.fromJson(b as Map),
        ],
        [
          for (final m in (j['members'] as List?) ?? const [])
            RecapPerson.fromJson(m as Map, people),
        ],
      );

  int _sum(int Function(RecapBook) f) => books.fold(0, (a, b) => a + f(b));
  int get readers => _sum((b) => b.readers);
  int get finished => _sum((b) => b.finished);
  int get dnf => _sum((b) => b.dnf);
  int get unfinished => _sum((b) => b.unfinished);
  int get notStarted => _sum((b) => b.notStarted);
  int get comments => _sum((b) => b.comments);
  int get pages => people.fold(0, (a, p) => a + p.pages);
  int get seconds => people.fold(0, (a, p) => a + p.seconds);
  int? get completionRate =>
      readers == 0 ? null : (100 * finished / readers).round();
  int? get dnfRate => readers == 0 ? null : (100 * dnf / readers).round();
  double? get avgDays {
    var days = 0.0, n = 0;
    for (final b in books) {
      if (b.avgDays == null) continue;
      days += b.avgDays! * b.finished;
      n += b.finished;
    }
    return n == 0 ? null : days / n;
  }
}

/// Everyone with the best score; more than one when they tie. Empty when
/// nobody has a score.
List<T> leaders<T>(
  Iterable<T> all,
  num? Function(T) score, {
  bool lowest = false,
}) {
  num? best;
  final out = <T>[];
  for (final x in all) {
    final s = score(x);
    if (s == null) continue;
    if (best == null || (lowest ? s < best : s > best)) {
      best = s;
      out.clear();
    }
    if (s == best) out.add(x);
  }
  return out;
}

/// Like [leaders], for awards: needs at least two to compare, and an award
/// that everyone wins says nothing, so it is left out.
List<T> _award<T>(
  Iterable<T> all,
  num? Function(T) score, {
  bool lowest = false,
}) {
  final scored = all.where((x) => score(x) != null).toList();
  if (scored.length < 2) return const [];
  final won = leaders(scored, score, lowest: lowest);
  return won.length == scored.length ? const [] : won;
}

num? _positive(num v) => v > 0 ? v : null;

// ───────────────────────── slides ─────────────────────────

sealed class RecapSlide {
  const RecapSlide();
}

class OpeningSlide extends RecapSlide {
  final String clubName;
  final int year;
  final List<YearEndBook> covers;
  const OpeningSlide(this.clubName, this.year, this.covers);
}

class NumberSlide extends RecapSlide {
  final String lead;
  final int value;
  final String unit;
  final String note;
  final String? versus; // compared with last year
  const NumberSlide(this.lead, this.value, this.unit, this.note, [this.versus]);
}

class ShelfSlide extends RecapSlide {
  final List<YearEndBook> books;
  final String? versus;
  const ShelfSlide(this.books, [this.versus]);
}

class OutcomeSlide extends RecapSlide {
  final List<RecapBook> books;
  final RecapTotals totals;
  final String? versus;
  const OutcomeSlide(this.books, this.totals, [this.versus]);
}

class GenreSlide extends RecapSlide {
  final List<MapEntry<String, int>> genres; // most read first
  const GenreSlide(this.genres);
}

/// Two opposite books, such as the longest and the shortest.
class VersusSlide extends RecapSlide {
  final String title;
  final String leftLabel, rightLabel;
  final List<YearEndBook> left, right;
  final String leftNote, rightNote;
  const VersusSlide(
    this.title,
    this.leftLabel,
    this.left,
    this.leftNote,
    this.rightLabel,
    this.right,
    this.rightNote,
  );
}

/// Guess before the next slide shows the answer.
class GuessSlide extends RecapSlide {
  final String question;
  final List<YearEndBook> options;
  final Set<String> answers;
  const GuessSlide(this.question, this.options, this.answers);
}

class BookSlide extends RecapSlide {
  final String award;
  final String? quote;
  final List<YearEndBook> winners;
  final String detail;
  final bool vote; // chosen by the club, not worked out
  final List<(YearEndBook, int)> runnersUp;
  final bool afterGuess;
  const BookSlide(
    this.award,
    this.quote,
    this.winners,
    this.detail, {
    this.vote = false,
    this.runnersUp = const [],
    this.afterGuess = false,
  });
  bool get tie => winners.length > 1;
}

class PeopleSlide extends RecapSlide {
  final String award;
  final String quote;
  final List<YearEndMember> winners;
  final String detail;
  const PeopleSlide(this.award, this.quote, this.winners, this.detail);
  bool get tie => winners.length > 1;
}

class CommentSlide extends RecapSlide {
  final String title;
  final String text;
  final YearEndMember? by;
  final String detail;
  const CommentSlide(this.title, this.text, this.by, this.detail);
}

class FinaleSlide extends RecapSlide {
  final String clubName;
  final int year;
  final List<(String, String)> facts;
  final YearEndBook? favorite;
  final List<YearEndMember> members;
  const FinaleSlide(
    this.clubName,
    this.year,
    this.facts,
    this.favorite,
    this.members,
  );
}

String _n(int v, String one, [String? many]) =>
    '${withCommas(v)} ${v == 1 ? one : many ?? '${one}s'}';

String withCommas(int v) =>
    '$v'.replaceAllMapped(RegExp(r'\B(?=(\d{3})+$)'), (_) => ',');

String _days(double d) {
  final v = d.round();
  return v < 1 ? 'less than a day' : _n(v, 'day');
}

/// '3 more than 2025', or null when there is no last year.
String? _versus(int now, int? before, int lastYear) {
  if (before == null) return null;
  if (now == before) return 'Same as $lastYear';
  return '${withCommas((now - before).abs())} ${now > before ? 'more' : 'fewer'} than $lastYear';
}

List<RecapSlide> buildStory(YearEndRound round) {
  final recap = round.recap!;
  final people = {
    for (final m in [...round.former, ...round.members]) m.id: m,
  };
  final now = RecapTotals.fromJson(recap, people);
  final before = round.lastYear == null
      ? null
      : RecapTotals.fromJson(round.lastYear!, people);
  final ly = round.year - 1;
  final books = now.books;
  final readers = now.people;
  final tracked = books.where((b) => b.tracked && b.readers > 0).toList();
  List<YearEndBook> covers(Iterable<RecapBook> l) => [
    for (final b in l) b.book,
  ];
  List<YearEndMember> names(Iterable<RecapPerson> l) => [
    for (final p in l) p.member,
  ];

  final slides = <RecapSlide>[
    OpeningSlide(round.clubName, round.year, covers(books)),
    if (books.isNotEmpty)
      ShelfSlide(
        covers(books),
        _versus(books.length, before?.books.length, ly),
      ),
  ];

  // ── the club's numbers ──
  if (now.pages > 0) {
    slides.add(
      NumberSlide(
        'Together you turned',
        now.pages,
        now.pages == 1 ? 'page' : 'pages',
        _pagesNote(now.pages),
        _versus(now.pages, _nullIfZero(before?.pages), ly),
      ),
    );
  }
  // minutes until there are enough hours to be worth saying
  if (now.seconds >= 60) {
    final hours = now.seconds >= 7200;
    int amount(int s) => hours ? (s / 3600).round() : s ~/ 60;
    final value = amount(now.seconds);
    final past = _nullIfZero(before?.seconds);
    slides.add(
      NumberSlide(
        'You spent',
        value,
        hours
            ? 'hours reading'
            : (value == 1 ? 'minute reading' : 'minutes reading'),
        'One chapter at a time.',
        _versus(value, past == null ? null : amount(past), ly),
      ),
    );
  }
  if (tracked.isNotEmpty) {
    final rate = before?.completionRate;
    slides.add(
      OutcomeSlide(
        tracked,
        now,
        rate == null
            ? null
            : rate == now.completionRate
            ? 'Same finish rate as $ly'
            : '$ly: $rate% finished',
      ),
    );
  }

  final genreCount = <String, int>{};
  for (final g in books.expand((b) => b.genres)) {
    genreCount[g] = (genreCount[g] ?? 0) + 1;
  }
  if (genreCount.isNotEmpty) {
    final sorted = genreCount.entries.toList()
      ..sort(
        (a, b) => b.value != a.value
            ? b.value.compareTo(a.value)
            : a.key.compareTo(b.key),
      );
    slides.add(GenreSlide(sorted.take(5).toList()));
  }

  // ── book against book ──
  void versus(
    String title,
    String hi,
    String lo,
    Iterable<RecapBook> from,
    num? Function(RecapBook) score,
    String Function(RecapBook) note,
  ) {
    final high = _award(from, score), low = _award(from, score, lowest: true);
    if (high.isEmpty || low.isEmpty) return; // one book, or all the same
    slides.add(
      VersusSlide(
        title,
        hi,
        covers(high),
        note(high.first),
        lo,
        covers(low),
        note(low.first),
      ),
    );
  }

  versus(
    'Big book, little book',
    'Longest',
    'Shortest',
    books,
    (b) => b.pages,
    (b) => _n(b.pages!, 'page'),
  );
  // one finisher isn't an average
  versus(
    'The marathon and the sprint',
    'Took the longest',
    'Flew by',
    tracked.where((b) => b.finished > 1),
    (b) => b.avgDays?.round(),
    (b) => '${_days(b.avgDays!)} on average',
  );

  // ── talking ──
  final talked = leaders(books, (b) => _positive(b.comments));
  if (talked.isNotEmpty) {
    slides.add(
      BookSlide(
        'Most discussed',
        'We had thoughts.',
        covers(talked),
        '${_n(talked.first.comments, 'comment')}${talked.length > 1 ? ' each' : ''}',
      ),
    );
  }
  final top = leaders([
    for (final b in books)
      for (final c in b.topComments)
        if (!SafetyService.blockedIds.value.contains(c['user'])) (b, c),
  ], (x) => _positive(_int(x.$2['likes'])));
  if (top.isNotEmpty) {
    final (b, c) = top.first;
    final more = top.length - 1;
    slides.add(
      CommentSlide(
        'Most liked comment',
        c['body'] as String,
        people[c['user']],
        '${_n(_int(c['likes']), 'like')} on ${b.book.title}'
            '${more == 0 ? '' : ', tied with ${_n(more, 'other comment')}'}',
      ),
    );
  }
  final threads = leaders(
    books,
    (b) => b.thread == null ? null : _int(b.thread!['replies']),
  );
  // the thread counts its first comment, so 3 is a comment and two replies
  if (threads.isNotEmpty && _int(threads.first.thread!['replies']) >= 3) {
    final t = threads.first.thread!;
    slides.add(
      CommentSlide(
        threads.length > 1 ? 'Longest threads (a tie!)' : 'Longest thread',
        t['quote'] as String,
        null,
        '${_n(_int(t['replies']), 'comment')} about this line in ${threads.first.book.title}',
      ),
    );
  }

  // ── member awards, from the recap spreadsheet ──
  final needed = math.min(3, tracked.length); // enough finished books to count
  void person(
    String award,
    String quote,
    List<RecapPerson> won,
    String Function(RecapPerson) detail,
  ) {
    if (won.isEmpty) return;
    slides.add(
      PeopleSlide(
        award,
        quote,
        names(won),
        '${detail(won.first)}${won.length > 1 ? ' each' : ''}',
      ),
    );
  }

  final timed = readers.where((p) => p.finished >= needed && needed > 0);
  num? speed(RecapPerson p) {
    final v = p.pagesPerMinute;
    return v == null || v <= 0 ? null : (v * 10).round() / 10;
  }

  person(
    'Speed Reader',
    'Blink and they\'ve already finished the book.',
    _award(timed, speed),
    (p) => '${speed(p)} pages a minute',
  );
  person(
    'Slow & Steady',
    'Still on Chapter 7, but we believe in you.',
    _award(timed, speed, lowest: true),
    (p) => '${speed(p)} pages a minute',
  );
  person(
    'First Finisher',
    'Done before we found our bookmarks.',
    _award(readers, (p) => p.first).where((p) => p.first > 0).toList(),
    (p) => 'First to finish ${_n(p.first, 'time')}',
  );
  person(
    'I\'ll Catch Up',
    'They said this three books ago.',
    _award(readers, (p) => p.last).where((p) => p.last > 0).toList(),
    (p) => 'Last to finish ${_n(p.last, 'time')}',
  );
  // everyone who read everything wins, even when that is the whole club
  final never = readers.where(
    (p) => tracked.length > 1 && p.finished == tracked.length,
  );
  person(
    'Never Skip',
    'No book left behind.',
    never.toList(),
    (p) => 'Finished all ${tracked.length} books',
  );
  person(
    'Most Consistent',
    'Same time tomorrow?',
    _award(readers, (p) => p.days).where((p) => p.days > 1).toList(),
    (p) => '${_n(p.days, 'day')} of reading',
  );
  person(
    'Longest Streak',
    'Do not break the chain.',
    _award(readers, (p) => p.streak).where((p) => p.streak > 1).toList(),
    (p) => '${_n(p.streak, 'day')} in a row',
  );
  person(
    'Just One More Chapter',
    'It\'s 3 AM. Put the book down.',
    _award(
      readers,
      (p) => (p.sitting * 100).round(),
    ).where((p) => p.sitting >= 0.1).toList(),
    (p) => '${(p.sitting * 100).round()}% of a book in one sitting',
  );
  person(
    'Professional Yapper',
    'We asked for thoughts. They gave us a TED Talk.',
    _award(readers, (p) => p.comments).where((p) => p.comments > 0).toList(),
    (p) => _n(p.comments, 'comment'),
  );
  if (now.comments > 0) {
    person(
      'Ghost Reader',
      'We know you\'re in the group chat. We just never see you.',
      _award(
        readers.where((p) => p.finished > 0),
        (p) => p.comments,
        lowest: true,
      ),
      (p) => '${_n(p.finished, 'book')} finished, ${_n(p.comments, 'comment')}',
    );
  }
  person(
    'Book Court Judge',
    'The defendant is guilty of bad writing.',
    _award(readers.where((p) => p.ratings >= 2), (p) => p.stars, lowest: true),
    (p) => '${p.stars!.toStringAsFixed(1)} stars on average',
  );
  person(
    'DNF Champion',
    'It\'s not giving. I\'m leaving.',
    _award(readers, (p) => p.dnf).where((p) => p.dnf > 0).toList(),
    (p) => _n(p.dnf, 'book left behind', 'books left behind'),
  );

  // ── book awards, from ratings and outcomes ──
  final quit = leaders(tracked, (b) => _positive(b.dnf));
  if (quit.isNotEmpty) {
    slides.add(
      BookSlide(
        'Most DNF\'d',
        'Somewhere along the way, you lost us.',
        covers(quit),
        '${_n(quit.first.dnf, 'reader')} gave up${quit.length > 1 ? ' on each' : ''}',
      ),
    );
  }
  final split = _award(
    books.where((b) => b.ratings > 1),
    (b) => b.starGap,
  ).where((b) => b.starGap >= 2).toList();
  if (split.isNotEmpty) {
    slides.add(
      BookSlide(
        'Most divisive',
        'Half of us loved it. Half of us wanted to throw it.',
        covers(split),
        '${split.first.starGap} stars between the best and worst rating',
      ),
    );
  }

  String rated(RecapBook b) =>
      '${b.stars!.toStringAsFixed(1)} stars from ${_n(b.ratings, 'reader')}';
  final worst = _award(books, (b) => b.stars, lowest: true);
  if (worst.isNotEmpty) {
    slides.add(
      BookSlide(
        'Who picked this?',
        'We would like to know what possessed you.',
        covers(worst),
        worst.length > 1
            ? '${worst.first.stars!.toStringAsFixed(1)} stars each'
            : rated(worst.first),
      ),
    );
  }

  final best = leaders(books, (b) => b.stars);
  if (best.isNotEmpty) {
    final rest = books.where((b) => !best.contains(b)).toList();
    final guess = best.length == 1 && rest.length >= 2;
    if (guess) {
      // same three, in the same order, on everyone's phone
      final options = [best.first, ...rest.take(2)]
        ..sort((a, b) => a.book.id.compareTo(b.book.id));
      slides.add(
        GuessSlide(
          'Which book did the club rate the highest?',
          covers(options),
          {best.first.book.id},
        ),
      );
    }
    slides.add(
      BookSlide(
        'Highest rated',
        'The one that had us in a chokehold.',
        covers(best),
        best.length > 1
            ? '${best.first.stars!.toStringAsFixed(1)} stars each'
            : rated(best.first),
        afterGuess: guess,
      ),
    );
  }

  // ── what the club voted for ──
  final byId = {for (final b in books) b.book.id: b.book};
  YearEndBook? favorite;
  for (final q in ((recap['questions'] as List?) ?? const []).cast<Map>()) {
    final votes =
        [
          for (final e in (q['votes'] as Map).entries)
            if (byId[e.key] != null) (byId[e.key]!, _int(e.value)),
        ]..sort(
          (a, b) => b.$2 != a.$2
              ? b.$2.compareTo(a.$2)
              : a.$1.title.compareTo(b.$1.title),
        );
    final won = leaders(votes, (v) => _positive(v.$2));
    if (won.isEmpty) continue; // everyone skipped it
    final total = votes.fold(0, (a, v) => a + v.$2);
    if (q['key'] == 'best_book' && won.length == 1) favorite = won.first.$1;
    slides.add(
      BookSlide(
        q['title'] as String,
        q['quote'] as String?,
        [for (final v in won) v.$1],
        won.length > 1
            ? '${_n(won.first.$2, 'vote')} each'
            : '${won.first.$2} of ${_n(total, 'vote')}',
        vote: true,
        runnersUp: votes.skip(won.length).take(2).toList(),
      ),
    );
  }
  favorite ??= best.length == 1 ? best.first.book : null;

  slides.add(
    FinaleSlide(
      round.clubName,
      round.year,
      [
        (withCommas(books.length), books.length == 1 ? 'book' : 'books'),
        if (now.pages > 0) (withCommas(now.pages), 'pages'),
        if (now.seconds >= 7200)
          (withCommas((now.seconds / 3600).round()), 'hours'),
        if (now.completionRate != null) ('${now.completionRate}%', 'finished'),
        if (now.comments > 0)
          (
            withCommas(now.comments),
            now.comments == 1 ? 'comment' : 'comments',
          ),
      ].take(4).toList(),
      favorite,
      names(readers),
    ),
  );
  return slides;
}

int? _nullIfZero(int? v) => v == 0 ? null : v;

String _pagesNote(int pages) {
  // printed pages are about 0.1 mm thick per leaf, two pages to a leaf
  final cm = pages * 0.005;
  if (cm < 20) return 'And every one of them counted.';
  return cm < 100
      ? 'Stacked up, that\'s a pile ${cm.round()} cm tall.'
      : 'Stacked up, that\'s a pile ${(cm / 100).toStringAsFixed(1)} meters tall.';
}
