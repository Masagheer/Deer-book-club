import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'package:deer_bookclub_app/models/home_club.dart';
import 'package:deer_bookclub_app/models/year_end.dart';

/// Everything the homepage shows about the bookclubs I'm in.
class MyClubs {
  final List<HomeClub> clubs;
  final Map<String, YearEndMember> people; // id -> name and picture
  const MyClubs(this.clubs, [this.people = const {}]);

  /// What I still have to read with my clubs, furthest along first.
  List<(HomeClub, HomeClubBook)> get toRead => [
        for (final c in clubs)
          if (c.current case final b? when b.toRead) (c, b),
      ]..sort((a, b) => b.$2.mine.value.compareTo(a.$2.mine.value));

  /// Every book my clubs finished, the latest first.
  List<(HomeClub, HomeClubBook)> get finished => [
        for (final c in clubs)
          for (final b in c.finished) (c, b),
      ]..sort((a, b) =>
          (b.$2.completedAt ?? '').compareTo(a.$2.completedAt ?? ''));
}

class MyClubsService {
  MyClubsService._();
  static SupabaseClient get _db => Supabase.instance.client;
  static String? get _me => _db.auth.currentUser?.id;
  static String _key(String me) => 'home_clubs_v1_$me';

  static const _faces = 3;

  /// The answer from last time, so the page is full before the internet is.
  static Future<MyClubs?> cached() async {
    final me = _me;
    if (me == null) return null;
    try {
      final raw = (await SharedPreferences.getInstance()).getString(_key(me));
      return raw == null ? null : _parse(jsonDecode(raw) as Map);
    } catch (e) {
      debugPrint('MY CLUBS CACHE ERROR: $e');
      return null;
    }
  }

  static Future<MyClubs> fetch() async {
    final me = _me;
    if (me == null) return const MyClubs([]);

    // the clubs, their books and my progress in them, in one request
    final rows = await _db
        .from('bookclub_members')
        .select('role, bookclubs(id, name, image_url, '
            'people:bookclub_members!bookclub_members_bookclub_id_fkey(count), '
            'faces:bookclub_members!bookclub_members_bookclub_id_fkey(user_id), '
            'books:bookclub_books!bookclub_books_bookclub_id_fkey('
            'id, bookclub_id, title, author, cover_url, epub_path, '
            'chapter_count, page_count, status, created_at, completed_at, '
            'mine:bookclub_book_progress!progress_book_fkey(progress, finished_at, dnf_at), '
            'done:bookclub_book_progress!progress_book_fkey(count)))')
        .eq('user_id', me)
        .eq('status', 'active')
        .eq('bookclubs.people.status', 'active')
        .eq('bookclubs.faces.status', 'active')
        .inFilter('bookclubs.books.status', ['reading', 'completed'])
        .eq('bookclubs.books.mine.user_id', me)
        .not('bookclubs.books.done.finished_at', 'is', null)
        .order('joined_at', ascending: false)
        .limit(_faces, referencedTable: 'bookclubs.faces');

    final ids = {
      for (final r in rows) ...?HomeClub.fromRow(r)?.faceIds,
    }.toList();
    var people = const <dynamic>[];
    if (ids.isNotEmpty) {
      try {
        people = await _db
            .rpc('get_profiles_basic', params: {'p_ids': ids}) as List;
      } catch (e) {
        debugPrint('MY CLUBS PEOPLE ERROR: $e'); // the count still shows
      }
    }

    final answer = {'clubs': rows, 'people': people};
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_key(me), jsonEncode(answer));
    return _parse(answer);
  }

  static MyClubs _parse(Map m) => MyClubs(
        [for (final r in m['clubs'] as List) ?HomeClub.fromRow(r as Map)],
        {
          for (final p in m['people'] as List)
            (p as Map)['id'] as String: YearEndMember(
              id: p['id'] as String,
              name: (p['username'] as String?) ?? 'Reader',
              avatar: p['avatar_url'] as String?,
            ),
        },
      );
}
