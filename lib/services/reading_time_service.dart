import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:uuid/uuid.dart';

import 'package:deer_bookclub_app/services/streak_service.dart';

/// Counts the minutes someone really reads in one book. Every page turn says
/// "still here"; a phone left open stops counting after [idleAfter].
class ReadingClock {
  static const idleAfter = Duration(minutes: 3);

  final String? bookId; // null for a personal book
  final DateTime Function() _now;

  DateTime? _lastSeen; // null = stopped
  Duration _read = Duration.zero;
  double? _from;
  double _gained = 0;

  ReadingClock({this.bookId, @visibleForTesting DateTime Function()? now})
    : _now = now ?? DateTime.now;

  /// [at] is where they are (0..1). [gained] is the page they just finished;
  /// leave it out for jumps, which aren't reading.
  void seen({double? at, double gained = 0}) {
    _count();
    _lastSeen = _now();
    _from ??= at;
    if (gained > 0) _gained += gained;
  }

  void _count() {
    final last = _lastSeen;
    if (last == null) return;
    final gap = _now().difference(last);
    if (!gap.isNegative) _read += gap > idleAfter ? idleAfter : gap;
  }

  /// Ends the session. Null when it was too short to be reading. [reached] is
  /// my progress in the book now.
  Map<String, dynamic>? stop({double? reached}) {
    _count();
    final session = _session(reached);
    _lastSeen = null;
    _read = Duration.zero;
    _from = null;
    _gained = 0;
    return session;
  }

  /// The session up to now, which goes on.
  Map<String, dynamic>? soFar({double? reached}) {
    if (_lastSeen == null) return null;
    _count();
    _lastSeen = _now();
    return _session(reached);
  }

  /// My place was moved to [reached] without reading.
  Map<String, dynamic> moved({required double from, required double reached}) =>
      {
        'id': const Uuid().v4(),
        'book_id': bookId,
        'ended_at': _now().toUtc().toIso8601String(),
        'seconds': 1, // the database wants some time
        'from_progress': from,
        'to_progress': from,
        'reached': reached,
        'jumped': true,
      };

  Map<String, dynamic>? _session(double? reached) {
    final seconds = _read.inSeconds;
    final from = _from;
    if (seconds < 5) return null;
    return {
      'id': const Uuid().v4(),
      'book_id': bookId,
      'ended_at': _now().toUtc().toIso8601String(),
      'seconds': seconds,
      'from_progress': from,
      'to_progress': from == null ? null : (from + _gained).clamp(0.0, 1.0),
      if (reached != null) 'reached': reached,
    };
  }
}

/// Keeps finished sessions on the phone until the server has them.
class ReadingTimeService {
  static SupabaseClient get _db => Supabase.instance.client;
  static Future<void> _queue = Future.value(); // one at a time

  /// A test that ends while something is being sent would block the next one.
  @visibleForTesting
  static void resetQueue() => _queue = Future.value();

  static const _maxKept = 1000;
  static const _batch = 100;

  static Future<void> add(Map<String, dynamic>? session) {
    final uid = _db.auth.currentUser?.id;
    if (session == null || uid == null) return Future.value();
    return _run(() async {
      final p = await SharedPreferences.getInstance();
      final kept = [...?p.getStringList(_key(uid)), jsonEncode(session)];
      await p.setStringList(
        _key(uid),
        kept.length > _maxKept ? kept.sublist(kept.length - _maxKept) : kept,
      );
      await _send(uid, p);
    });
  }

  /// Sends what is still waiting, for example after being offline.
  static Future<void> flush() {
    final uid = _db.auth.currentUser?.id;
    if (uid == null) return Future.value();
    return _run(() async => _send(uid, await SharedPreferences.getInstance()));
  }

  static String _key(String uid) => 'reading_sessions_$uid';

  static Future<void> _run(Future<void> Function() job) =>
      _queue = _queue.then((_) => job()).catchError((Object e) {
        debugPrint('READING TIME ERROR: $e'); // stays on the phone
      });

  static Future<void> _send(String uid, SharedPreferences p) async {
    while (_db.auth.currentUser?.id == uid) {
      final waiting = p.getStringList(_key(uid)) ?? const [];
      if (waiting.isEmpty) return;
      final batch = waiting.take(_batch).toList();
      await _db
          .rpc(
            'log_reading_sessions',
            params: {
              'p_sessions': [for (final s in batch) jsonDecode(s)],
              'p_offset': StreakService.offsetMinutes,
            },
          )
          .timeout(const Duration(seconds: 10));
      await p.setStringList(_key(uid), waiting.skip(batch.length).toList());
    }
  }

  /// Everything read today, personal books included.
  static Future<Duration?> today() async {
    try {
      await flush();
      final s = await _db.rpc(
        'my_reading_seconds_today',
        params: {'p_offset': StreakService.offsetMinutes},
      );
      return Duration(seconds: (s as num?)?.toInt() ?? 0);
    } catch (e) {
      debugPrint('READING TODAY ERROR: $e');
      return null;
    }
  }

  // ───────────── the daily goal, kept on this phone ─────────────

  static const goals = [5, 10, 15, 20, 30, 45, 60];

  static Future<int> goalMinutes() async =>
      (await SharedPreferences.getInstance()).getInt(
        'reading_goal_${_db.auth.currentUser?.id}',
      ) ??
      goals.first;

  static Future<void> setGoal(int minutes) async =>
      (await SharedPreferences.getInstance()).setInt(
        'reading_goal_${_db.auth.currentUser?.id}',
        minutes,
      );
}
