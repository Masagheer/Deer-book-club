import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

String ymd(DateTime d) =>
    '${d.year.toString().padLeft(4, '0')}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';

class StreakSummary {
  final int current;
  final int longest;
  final bool readToday;
  final String today; // the user's local day, yyyy-MM-dd
  final Set<String> days;
  final int acorns;
  final int acornsToday;

  const StreakSummary({
    required this.current,
    required this.longest,
    required this.readToday,
    required this.today,
    required this.days,
    required this.acorns,
    required this.acornsToday,
  });

  factory StreakSummary.fromJson(Map<String, dynamic> j) => StreakSummary(
        current: (j['current'] as num?)?.toInt() ?? 0,
        longest: (j['longest'] as num?)?.toInt() ?? 0,
        readToday: j['read_today'] == true,
        today: (j['today'] as String?) ?? ymd(DateTime.now()),
        days: ((j['days'] as List?) ?? const []).map((e) => '$e').toSet(),
        acorns: (j['acorns'] as num?)?.toInt() ?? 0,
        acornsToday: (j['acorns_today'] as num?)?.toInt() ?? 0,
      );

  Map<String, dynamic> toJson() => {
        'current': current,
        'longest': longest,
        'read_today': readToday,
        'today': today,
        'days': days.toList(),
        'acorns': acorns,
        'acorns_today': acornsToday,
      };
}

class PeriodBook {
  final String id;
  final String title;
  final String author;
  final String? coverUrl;
  final int daysRead;
  final double progress;

  const PeriodBook({
    required this.id,
    required this.title,
    required this.author,
    required this.coverUrl,
    required this.daysRead,
    required this.progress,
  });
}

class StreakService {
  static SupabaseClient get _db => Supabase.instance.client;
  static String? get _uid => _db.auth.currentUser?.id;

  /// The newest summary, so the home card updates when you come back.
  static final ValueNotifier<StreakSummary?> latest = ValueNotifier(null);

  static int get offsetMinutes => DateTime.now().timeZoneOffset.inMinutes;

  static Future<StreakSummary?> cached() async {
    final uid = _uid;
    if (uid == null) return null;
    try {
      final p = await SharedPreferences.getInstance();
      final raw = p.getString('streak_cache_$uid');
      if (raw == null) return null;
      return StreakSummary.fromJson(
          Map<String, dynamic>.from(jsonDecode(raw) as Map));
    } catch (_) {
      return null;
    }
  }

  static Future<StreakSummary?> fetch() async {
    final uid = _uid;
    if (uid == null) return null;
    try {
      final res = await _db
          .rpc('my_streak_summary', params: {'p_offset': offsetMinutes})
          .timeout(const Duration(seconds: 8));
      final s = StreakSummary.fromJson(Map<String, dynamic>.from(res as Map));
      latest.value = s;
      final p = await SharedPreferences.getInstance();
      await p.setString('streak_cache_$uid', jsonEncode(s.toJson()));
      return s;
    } catch (e) {
      debugPrint('STREAK FETCH ERROR: $e');
      return null;
    }
  }

  /// Tells the server this phone's timezone, so "today" is the user's today.
  static Future<void> syncTimezone() async {
    final uid = _uid;
    if (uid == null) return;
    try {
      final p = await SharedPreferences.getInstance();
      final key = 'tz_offset_synced_$uid';
      if (p.getInt(key) == offsetMinutes) return;
      await _db
          .from('profiles')
          .update({'tz_offset_minutes': offsetMinutes}).eq('id', uid);
      await p.setInt(key, offsetMinutes);
    } catch (e) {
      debugPrint('TZ SYNC ERROR: $e');
    }
  }

  static Future<bool> alreadyCelebrated(String today) async {
    final p = await SharedPreferences.getInstance();
    return p.getString('streak_celebrated_$_uid') == today;
  }

  static Future<void> markCelebrated(String today) async {
    final p = await SharedPreferences.getInstance();
    await p.setString('streak_celebrated_$_uid', today);
  }

  static Future<List<PeriodBook>> books(DateTime from) async {
    final res = await _db.rpc('my_period_books', params: {'p_from': ymd(from)});
    return (res as List).map((r) {
      final m = Map<String, dynamic>.from(r as Map);
      return PeriodBook(
        id: m['book_id'] as String,
        title: (m['title'] as String?) ?? '',
        author: (m['author'] as String?) ?? '',
        coverUrl: m['cover_url'] as String?,
        daysRead: (m['days_read'] as num?)?.toInt() ?? 0,
        progress: (m['progress'] as num?)?.toDouble() ?? 0,
      );
    }).toList();
  }

  static Future<int> clubAcorns(String clubId) async {
    try {
      final res = await _db.rpc('club_acorns', params: {'p_club': clubId});
      return (res as num?)?.toInt() ?? 0;
    } catch (e) {
      debugPrint('CLUB ACORNS ERROR: $e');
      return 0;
    }
  }
}