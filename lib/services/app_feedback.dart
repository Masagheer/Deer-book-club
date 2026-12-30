import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'package:deer_bookclub_app/services/app_usage.dart';

/// What people think of the app. Goes to the owner's App stats page only, not
/// to a store.
class AppFeedback {
  AppFeedback._();
  static SupabaseClient get _db => Supabase.instance.client;

  static const _quietFor = Duration(days: 90);
  static String get _key => 'feedback_closed_${_db.auth.currentUser?.id}';

  /// The database says yes to people who opened the app on a few days and did
  /// not answer lately. The phone remembers who closed the question.
  static Future<bool> shouldAsk() async {
    if (_db.auth.currentUser == null) return false;
    final prefs = await SharedPreferences.getInstance();
    final closed = DateTime.tryParse(prefs.getString(_key) ?? '');
    if (closed != null && DateTime.now().difference(closed) < _quietFor) {
      return false;
    }
    return await _db.rpc('should_ask_feedback') == true;
  }

  static Future<void> dontAskAgain() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_key, DateTime.now().toIso8601String());
  }

  static Future<void> send(int stars, String message) =>
      _db.rpc('send_app_feedback', params: {
        'p_stars': stars,
        'p_message': message,
        'p_platform': AppUsage.platform,
        'p_version': AppUsage.instance.version,
      });
}
