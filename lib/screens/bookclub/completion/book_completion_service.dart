import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'package:deer_bookclub_app/models/book.dart';
import 'package:deer_bookclub_app/models/book_progress.dart';

class PastBook {
  final Book book;
  final String source; // app | imported
  final DateTime? completedAt;
  final DateTime? cleanupAfter;
  final bool cleaned;
  final double? avgRating;
  final int ratingCount;
  final DateTime? startedOn;

  /// The club stopped reading it. It never counts as completed.
  final bool dropped;

  /// How it ended for me. Null when that isn't known.
  final ReadingStatus? mine;

  const PastBook({
    required this.book,
    required this.source,
    required this.completedAt,
    required this.cleanupAfter,
    required this.cleaned,
    required this.avgRating,
    required this.ratingCount,
    this.startedOn,
    this.dropped = false,
    this.mine,
  });

  bool get canSaveCopy =>
      source == 'app' &&
      !cleaned &&
      cleanupAfter != null &&
      cleanupAfter!.isAfter(DateTime.now());
}

class MemberResult {
  final String userId;
  final String name;
  final String? avatar;
  final double progress;
  final String outcome; // finished | dnf | unfinished | not_started | read
  final DateTime? startedAt;
  final DateTime? finishedAt;
  final int? stars;

  const MemberResult({
    required this.userId,
    required this.name,
    required this.avatar,
    required this.progress,
    required this.outcome,
    required this.finishedAt,
    required this.stars,
    this.startedAt,
  });

  /// How long it took to read, for those who finished.
  Duration? get readingTime => startedAt == null || finishedAt == null
      ? null
      : finishedAt!.difference(startedAt!);
}

/// The club's numbers for one finished book.
class BookSummary {
  final int members, finished, dnf, unfinished;
  final Duration? average;
  final MemberResult? first, last; // only when more than one member finished

  const BookSummary._(this.members, this.finished, this.dnf, this.unfinished,
      this.average, this.first, this.last);

  factory BookSummary.of(List<MemberResult> results) {
    int count(String outcome) =>
        results.where((r) => r.outcome == outcome).length;
    final done = results.where((r) => r.finishedAt != null).toList()
      ..sort((a, b) => a.finishedAt!.compareTo(b.finishedAt!));
    final times = [for (final r in done) ?r.readingTime];
    return BookSummary._(
      results.length,
      done.length,
      count('dnf'),
      count('unfinished'),
      times.isEmpty
          ? null
          : times.reduce((a, b) => a + b) ~/ times.length,
      done.length > 1 ? done.first : null,
      done.length > 1 ? done.last : null,
    );
  }

  static String days(Duration d) {
    final n = (d.inHours / 24).round();
    return n < 1 ? 'under a day' : '$n ${n == 1 ? 'day' : 'days'}';
  }
}

class BookCompletionService {
  static SupabaseClient get _db => Supabase.instance.client;
  static String? get myId => _db.auth.currentUser?.id;

  static Book bookFromRow(Map<String, dynamic> d) => Book(
        path: '',
        title: d['title'] as String,
        author: d['author'] as String,
        coverPath: null,
        id: d['id'] as String,
        bookclubId: d['bookclub_id'] as String,
        coverUrl: d['cover_url'] as String?,
        epubPath: (d['epub_path'] as String?) ?? '',
        chapterCount: d['chapter_count'] as int?,
        startedAt: d['created_at'] as String?,
      );

  static DateTime? _date(dynamic v) =>
      v == null ? null : DateTime.parse(v as String).toLocal();

  // ---- the shelf ----

  static Future<List<PastBook>> loadPastBooks(String clubId) =>
      _pastBooks('bookclub_id', clubId);

  /// One finished book, or null when it is gone or still being read.
  static Future<PastBook?> loadPastBook(String bookId) async =>
      (await _pastBooks('id', bookId)).firstOrNull;

  static Future<List<PastBook>> _pastBooks(String column, String value) async {
    final rows = List<Map<String, dynamic>>.from(await _db
        .from('bookclub_books')
        .select()
        .eq(column, value)
        .inFilter('status', ['completed', 'dropped'])
        .order('completed_at', ascending: false, nullsFirst: false));
    if (rows.isEmpty) return [];

    final ids = rows.map((r) => r['id'] as String).toList();
    final ratings = List<Map<String, dynamic>>.from(await _db
        .from('book_ratings')
        .select('book_id, stars')
        .inFilter('book_id', ids));

    final me = myId;
    final progress = me == null
        ? const <Map<String, dynamic>>[]
        : List<Map<String, dynamic>>.from(await _db
            .from('bookclub_book_progress')
            .select('bookclub_book_id, progress, finished_at, dnf_at')
            .eq('user_id', me)
            .inFilter('bookclub_book_id', ids));
    final mine = {
      for (final p in progress)
        p['bookclub_book_id']: BookProgress.fromRow(p).status,
    };

    final sums = <String, int>{};
    final counts = <String, int>{};
    for (final r in ratings) {
      final id = r['book_id'] as String;
      sums[id] = (sums[id] ?? 0) + (r['stars'] as int);
      counts[id] = (counts[id] ?? 0) + 1;
    }

    return rows.map((r) {
      final id = r['id'] as String;
      final n = counts[id] ?? 0;
      return PastBook(
        book: bookFromRow(r),
        source: (r['source'] as String?) ?? 'app',
        completedAt: _date(r['completed_at']),
        cleanupAfter: _date(r['cleanup_after']),
        cleaned: r['cleaned_at'] != null,
        avgRating: n == 0 ? null : sums[id]! / n,
        ratingCount: n,
        startedOn: _date(r['started_on']),
        dropped: r['status'] == 'dropped',
        mine: mine[id] ?? ReadingStatus.notStarted,
      );
    }).toList();
  }

  // ---- add past books ----

  static Future<void> addPastBook({
    required String bookclubId,
    required String title,
    required String author,
    String? coverUrl,
    String? externalSource,
    String? externalId,
    DateTime? started,
    DateTime? finished,
    int? pages,
  }) async {
    String? d(DateTime? x) => x?.toIso8601String().substring(0, 10);
    await _db.rpc('add_past_book', params: {
      'p_club': bookclubId,
      'p_title': title,
      'p_author': author,
      'p_cover_url': coverUrl,
      'p_external_source': externalSource,
      'p_external_id': externalId,
      'p_started': d(started),
      'p_finished': d(finished),
      'p_pages': pages,
    });
  }

  /// Works for books read in the app and added ones (owner / admin only).
  static Future<void> removePastBook(String bookId) async {
    final res = await _db.functions
        .invoke('delete-bookclub-book', body: {'bookId': bookId});
    if (res.status != 200) {
      throw Exception(res.data?['error'] ?? 'Could not remove the book');
    }
  }

  // ---- ratings ----

  static Future<int?> myRating(String bookId) async {
    final me = myId;
    if (me == null) return null;
    try {
      final row = await _db
          .from('book_ratings')
          .select('stars')
          .eq('book_id', bookId)
          .eq('user_id', me)
          .maybeSingle();
      return row?['stars'] as int?;
    } catch (e) {
      debugPrint('MY RATING ERROR: $e');
      return null;
    }
  }

  static Future<void> saveRating({
    required Book book,
    required int stars,
  }) async {
    await _db.from('book_ratings').upsert(
      {
        'book_id': book.id,
        'bookclub_id': book.bookclubId,
        'user_id': myId,
        'stars': stars,
      },
      onConflict: 'book_id,user_id',
    );
  }

  // ---- how everyone did ----

  static Future<bool> iFinished(String bookId) async {
    final me = myId;
    if (me == null) return false;
    try {
      final row = await _db
          .from('bookclub_book_progress')
          .select('finished_at')
          .eq('bookclub_book_id', bookId)
          .eq('user_id', me)
          .maybeSingle();
      return row?['finished_at'] != null;
    } catch (_) {
      return false;
    }
  }

  static Future<List<MemberResult>> loadResults(
      String bookId, String clubId,
      {bool imported = false, DateTime? closedAt}) async {
    final progress = List<Map<String, dynamic>>.from(await _db
        .from('bookclub_book_progress')
        .select('user_id, progress, started_at, finished_at, dnf_at')
        .eq('bookclub_book_id', bookId));
    final members = List<Map<String, dynamic>>.from(await _db
        .from('bookclub_members')
        .select('user_id, joined_at')
        .eq('bookclub_id', clubId)
        .eq('status', 'active'));
    // someone who joined after the book closed never had the chance to read it
    if (closedAt != null) {
      members.removeWhere(
          (m) => _date(m['joined_at'])?.isAfter(closedAt) ?? false);
    }
    final ratings = List<Map<String, dynamic>>.from(await _db
        .from('book_ratings')
        .select('user_id, stars')
        .eq('book_id', bookId));

      final ids = imported
        ? <String>{
            for (final r in ratings)
              if (r['user_id'] != null) r['user_id'] as String,
          }
        : <String>{
            for (final p in progress) p['user_id'] as String,
            for (final m in members) m['user_id'] as String,
            for (final r in ratings)
              if (r['user_id'] != null) r['user_id'] as String,
          };
    if (ids.isEmpty) return [];

    final profiles = List<Map<String, dynamic>>.from(await _db
        .from('profiles')
        .select('id, username, avatar_url')
        .inFilter('id', ids.toList()));

    final progressBy = {for (final p in progress) p['user_id'] as String: p};
    final ratingBy = {
      for (final r in ratings)
        if (r['user_id'] != null) r['user_id'] as String: r
    };
    final profileBy = {for (final p in profiles) p['id'] as String: p};

    final out = <MemberResult>[];
    for (final id in ids) {
      final p = progressBy[id];
      final prog = (p?['progress'] as num?)?.toDouble() ?? 0.0;
      String outcome;
      if (imported) {
        outcome = 'read';
      }
      else if (p?['finished_at'] != null) {
        outcome = 'finished';
      } else if (p?['dnf_at'] != null) {
        outcome = 'dnf';
      } else if (prog > 0) {
        outcome = 'unfinished';
      } else {
        outcome = 'not_started';
      }
      out.add(MemberResult(
        userId: id,
        name: (profileBy[id]?['username'] as String?) ?? 'Former member',
        avatar: profileBy[id]?['avatar_url'] as String?,
        progress: prog,
        outcome: outcome,
        startedAt: _date(p?['started_at']),
        finishedAt: _date(p?['finished_at']),
        stars: ratingBy[id]?['stars'] as int?,
      ));
    }

    // finishers first, fastest on top; then by how far they got
    out.sort((a, b) {
      final af = a.finishedAt, bf = b.finishedAt;
      if (af != null && bf != null) return af.compareTo(bf);
      if (af != null) return -1;
      if (bf != null) return 1;
      return b.progress.compareTo(a.progress);
    });
    return out;
  }

  // ---- actions ----

  static Future<void> markDnf(String bookId) async {
    await _db.rpc('mark_dnf', params: {'p_book': bookId});
  }

  /// The whole club stops reading it.
  static Future<void> dropBook(String bookId) async {
    await _db.rpc('drop_book', params: {'p_book': bookId});
  }

  static Future<void> forceComplete(String bookId) async {
    await _db.rpc('complete_book', params: {'p_book': bookId});
  }

  static Future<String?> bookStatus(String bookId) async {
    final row = await _db
        .from('bookclub_books')
        .select('status')
        .eq('id', bookId)
        .maybeSingle();
    return row?['status'] as String?;
  }
}