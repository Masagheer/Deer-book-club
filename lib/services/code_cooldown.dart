import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

/// The wait between two emailed codes for the same address.
///
/// Saved on the phone, so leaving the code page, coming back through log in or
/// "Forgot Password", or restarting the app doesn't reset it.
class CodeCooldown {
  CodeCooldown._();

  static const wait = Duration(seconds: 60);
  @visibleForTesting
  static DateTime Function() clock = DateTime.now;
  static DateTime get now => clock();

  static const _prefsKey = 'code_cooldowns';

  static String _id(OtpType type, String email) =>
      '${type.name}:${email.trim().toLowerCase()}';

  static Map<String, int> _read(SharedPreferences prefs) {
    try {
      return (jsonDecode(prefs.getString(_prefsKey) ?? '{}') as Map)
          .map((k, v) => MapEntry(k as String, v as int));
    } catch (_) {
      return {};
    }
  }

  static bool _active(int until, DateTime now) {
    final left = until - now.millisecondsSinceEpoch;
    // Longer than any wait we set means the phone's clock was moved back.
    return left > 0 && left <= wait.inMilliseconds;
  }

  /// How long until another code may be sent. Zero when it's allowed now.
  static Future<Duration> remaining(OtpType type, String email) async {
    final until = _read(await SharedPreferences.getInstance())[_id(type, email)];
    final now = CodeCooldown.now;
    if (until == null || !_active(until, now)) return Duration.zero;
    return Duration(milliseconds: until - now.millisecondsSinceEpoch);
  }

  static Future<void> start(
    OtpType type,
    String email, [
    Duration length = wait,
  ]) async {
    final prefs = await SharedPreferences.getInstance();
    final now = CodeCooldown.now;
    final all = _read(prefs)..removeWhere((_, until) => !_active(until, now));
    final capped = length > wait ? wait : length;
    all[_id(type, email)] = now.add(capped).millisecondsSinceEpoch;
    await prefs.setString(_prefsKey, jsonEncode(all));
  }

  /// Runs [send] unless a code went out too recently. Returns whether it ran.
  /// A failed send leaves the button free, unless the server said to wait.
  static Future<bool> send(
    OtpType type,
    String email,
    Future<void> Function() send,
  ) async {
    if (await remaining(type, email) > Duration.zero) return false;
    try {
      await send();
    } on AuthException catch (e) {
      await noteRefusal(type, email, e);
      rethrow;
    }
    await start(type, email);
    return true;
  }

  static bool isRefusal(AuthException e) =>
      e.statusCode == '429' || e.code == 'over_email_send_rate_limit';

  /// Copies the server's own wait when it names one ("... only request this
  /// after 42 seconds"): a code did go out recently. Its hourly limit names no
  /// seconds and means no code was sent, so that one starts no wait here.
  static Future<void> noteRefusal(
    OtpType type,
    String email,
    AuthException e,
  ) async {
    final seconds = RegExp(r'after (\d+) second').firstMatch(e.message)?[1];
    if (seconds == null || !isRefusal(e)) return;
    await start(type, email, Duration(seconds: int.parse(seconds)));
  }
}
