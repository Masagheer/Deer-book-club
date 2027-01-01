import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'package:deer_bookclub_app/models/home_club.dart';
import 'package:deer_bookclub_app/models/year_end.dart';
import 'package:deer_bookclub_app/services/year_end_service.dart';

/// Something other members did with a book of one of my clubs.
class ClubActivity {
  final HomeClub club;
  final HomeClubBook item;
  final DateTime at; // the latest one
  final int count; // comments, or people who finished
  final YearEndMember? who; // who finished last; null for comments
  const ClubActivity({
    required this.club,
    required this.item,
    required this.at,
    required this.count,
    this.who,
  });

  String get title {
    final book = item.book.title;
    if (who == null) {
      return '$count new ${count == 1 ? 'comment' : 'comments'} on $book';
    }
    final others = switch (count - 1) {
      0 => '',
      1 => ' and 1 other',
      final n => ' and $n others',
    };
    return '${who!.name}$others finished $book';
  }
}

class HomeNewsData {
  final List<YearEndRound> rounds;
  final List<ClubActivity> activity; // the latest first
  const HomeNewsData({this.rounds = const [], this.activity = const []});
}

/// What is new in my bookclubs this week, for the homepage.
class HomeNewsService {
  HomeNewsService._();
  static SupabaseClient get _db => Supabase.instance.client;

  static const _days = 7;

  /// A part that can't be loaded is left out.
  static Future<HomeNewsData> fetch(List<HomeClub> clubs) async {
    final me = _db.auth.currentUser?.id;
    if (me == null || clubs.isEmpty) return const HomeNewsData();
    final books = {
      for (final c in clubs)
        // people still talk about the last few books too
        for (final b in [?c.current, ...c.finished.take(3)])
          b.book.id!: (c, b),
    };
    final since = DateTime.now()
        .toUtc()
        .subtract(const Duration(days: _days))
        .toIso8601String();

    final (rounds, finished, comments) = await (
      _try(_rounds),
      _try(() => _finished(me, books, since)),
      _try(() => _comments(me, books, since)),
    ).wait;
    return HomeNewsData(
      rounds: rounds,
      activity: [...finished, ...comments]
        ..sort((a, b) => b.at.compareTo(a.at)),
    );
  }

  static Future<List<T>> _try<T>(Future<List<T>> Function() job) async {
    try {
      return await job();
    } catch (e) {
      debugPrint('HOME NEWS ERROR: $e');
      return [];
    }
  }

  static Future<List<YearEndRound>> _rounds() async => [
        for (final r in await YearEndService.mine())
          if (r.books.isNotEmpty && !r.closed) r,
      ];

  static Future<List<ClubActivity>> _finished(String me,
      Map<String, (HomeClub, HomeClubBook)> books, String since) async {
    if (books.isEmpty) return [];
    final rows = await _db
        .from('bookclub_book_progress')
        .select('user_id, bookclub_book_id, finished_at')
        .inFilter('bookclub_book_id', books.keys.toList())
        .neq('user_id', me)
        .isFilter('dnf_at', null)
        .gte('finished_at', since)
        .order('finished_at', ascending: false)
        .limit(50);
    if (rows.isEmpty) return [];
    final byBook = <String, List<Map>>{};
    for (final r in rows) {
      (byBook[r['bookclub_book_id'] as String] ??= []).add(r);
    }
    final people = await _db.rpc('get_profiles_basic', params: {
      'p_ids': [
        for (final l in byBook.values) l.first['user_id'],
      ].toSet().toList(),
    }) as List;
    final names = {for (final p in people) (p as Map)['id']: p};
    return [
      for (final MapEntry(key: id, value: list) in byBook.entries)
        if ((books[id], names[list.first['user_id']])
            case ((final club, final item), final Map p))
          ClubActivity(
            club: club,
            item: item,
            at: DateTime.parse(list.first['finished_at'] as String),
            count: list.length,
            who: YearEndMember(
              id: p['id'] as String,
              name: (p['username'] as String?) ?? 'Reader',
              avatar: p['avatar_url'] as String?,
            ),
          ),
    ];
  }

  static Future<List<ClubActivity>> _comments(String me,
      Map<String, (HomeClub, HomeClubBook)> books, String since) async {
    if (books.isEmpty) return [];
    final rows = await _db
        .from('comments')
        .select('book_id, created_at')
        .inFilter('book_id', books.keys.toList())
        .neq('user_id', me)
        .gte('created_at', since)
        .order('created_at', ascending: false)
        .limit(200);
    final byBook = <String, List<Map>>{};
    for (final r in rows) {
      (byBook[r['book_id'] as String] ??= []).add(r);
    }
    return [
      for (final MapEntry(key: id, value: list) in byBook.entries)
        if (books[id] case (final club, final item))
          ClubActivity(
            club: club,
            item: item,
            at: DateTime.parse(list.first['created_at'] as String),
            count: list.length,
          ),
    ];
  }
}
