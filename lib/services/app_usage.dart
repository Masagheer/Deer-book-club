import 'dart:async';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:uuid/uuid.dart';

/// Tells our own database that the app was opened, and what went wrong in it.
/// The owner sees the result on the App stats page.
///
/// Errors are found on their own: anything nobody catches, and every
/// `debugPrint('... ERROR: $e')` in a catch block. So keep writing those.
class AppUsage with WidgetsBindingObserver {
  AppUsage._();
  static final instance = AppUsage._();

  /// Coming back after this long counts as opening the app again.
  static const _awayFor = Duration(minutes: 30);
  static const _maxErrors = 20; // each time the app runs
  static const _installKey = 'app_install_id';

  String? _install;
  String _version = 'unknown';
  String get version => _version;
  final _seen = <String>{};
  final _waiting = <Map<String, dynamic>>[]; // found before _install was known

  String? _countedUser;
  bool _counted = false; // false until the server has heard about this opening
  DateTime? _leftAt;

  static String get platform => Platform.isAndroid
      ? 'android'
      : Platform.isIOS
          ? 'ios'
          : 'other';

  // ───────────────────────── errors ─────────────────────────

  /// Call first in main(), so problems while starting are caught too.
  /// While developing, errors are only printed, not sent.
  void watchErrors({@visibleForTesting bool always = false}) {
    if (kDebugMode && !always) return;

    final showError = FlutterError.onError;
    FlutterError.onError = (details) {
      showError?.call(details);
      // a picture that is gone or still loading without internet
      if (details.library == 'image resource service') return;
      report(details.exception, stack: details.stack, caught: false);
    };

    PlatformDispatcher.instance.onError = (error, stack) {
      report(error, stack: stack, caught: false);
      return false; // still printed
    };

    final printLine = debugPrint;
    debugPrint = (message, {wrapWidth}) {
      printLine(message, wrapWidth: wrapWidth);
      if (message != null && _isProblem.hasMatch(message)) report(message);
    };
  }

  static final _isProblem = RegExp(r'\b(ERROR|FAILED)\b');

  // No internet, or something the person can put right: nothing for us to fix.
  static final _notOurs = RegExp(
    'SocketException|Failed host lookup|TimeoutException|HandshakeException|'
    'ClientException|RetryableFetch|Connection (closed|reset|refused|timed out)|'
    'Network is unreachable|connection abort|'
    'blocked_words|too_many_reports|too_many_feedback|invalid_credentials|'
    'Invalid login credentials|otp_expired|user_already_exists',
    caseSensitive: false,
  );

  void report(Object error, {StackTrace? stack, bool caught = true}) {
    try {
      final text = error.toString();
      if (_notOurs.hasMatch(text)) return;
      final message = clean(text);
      if (message.isEmpty ||
          _seen.length >= _maxErrors ||
          !_seen.add(message)) {
        return;
      }
      final trace = stack?.toString().trim() ?? '';
      final row = {
        'p_kind': caught ? 'caught' : 'uncaught',
        'p_message': message,
        'p_stack': trace.isEmpty
            ? null
            : trace.substring(0, trace.length.clamp(0, 4000)),
      };
      _install == null ? _waiting.add(row) : unawaited(_sendError(row));
    } catch (_) {
      // counting errors must never cause one
    }
  }

  Future<void> _sendError(Map<String, dynamic> row) => _call('app_error', row);

  /// The first line of an error, without anything that says who had it or what
  /// they were reading or writing.
  @visibleForTesting
  static String clean(String error) {
    var s = error.trim().split('\n').first;
    void swap(String pattern, String by) =>
        s = s.replaceAll(RegExp(pattern, caseSensitive: false), by);
    // the database repeats the row it refused
    swap(r'details: .*?(?=, hint:|$)', 'details: <hidden>');
    swap(r'Failing row contains.*', '<hidden>');
    swap(r'(for type \w+|FormatException[^"]*): ".*?"', r'<hidden>');
    swap(r'[a-z][a-z0-9+.-]*://\S+', '<link>');
    swap(r'[^\s@"=(<]+@[^\s@]+\.[a-z]+', '<email>');
    swap(r'[0-9a-f]{8}(-[0-9a-f]{4}){3}-[0-9a-f]{12}', '<id>');
    swap("/(data|storage|var|private|Users|home)/[^'\",)]*", '<file>');
    swap(r'[\w.-]{40,}', '<key>');
    return s.length > 300 ? s.substring(0, 300) : s;
  }

  // ───────────────────────── opening the app ─────────────────────────

  /// Call after Supabase.initialize. Never holds up the first screen.
  Future<void> start() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      var id = prefs.getString(_installKey);
      if (id == null) {
        id = const Uuid().v4();
        await prefs.setString(_installKey, id);
      }
      final info = await PackageInfo.fromPlatform();
      _version = '${info.version}+${info.buildNumber}';
      _install = id;
    } catch (_) {
      return;
    }
    for (final row in _waiting) {
      unawaited(_sendError(row));
    }
    _waiting.clear();

    WidgetsBinding.instance.addObserver(this);
    Supabase.instance.client.auth.onAuthStateChange.listen(
      (data) {
        // someone signed in, or switched to another of their accounts
        final id = data.session?.user.id;
        if (id != null && id != _countedUser) unawaited(_opened());
      },
      onError: (_) {},
    );
    if (!_counted) await _opened();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.paused) {
      _leftAt = DateTime.now();
    } else if (state == AppLifecycleState.resumed) {
      final left = _leftAt;
      _leftAt = null;
      final away = left != null && DateTime.now().difference(left) >= _awayFor;
      if (away || !_counted) unawaited(_opened());
    }
  }

  Future<void> _opened() async {
    // set before the answer, so two events at once are not counted twice
    final user = Supabase.instance.client.auth.currentUser?.id;
    _countedUser = user;
    _counted = true;
    if (!await _call('app_opened', {}) && _countedUser == user) {
      _countedUser = null;
      _counted = false; // offline: tried again when they come back to the app
    }
  }

  // ───────────────────────── sending ─────────────────────────

  Future<bool> _call(String name, Map<String, dynamic> more) async {
    try {
      await Supabase.instance.client.rpc(name, params: {
        'p_install': _install,
        'p_platform': platform,
        'p_version': _version,
        ...more,
      }).timeout(const Duration(seconds: 15));
      return true;
    } catch (_) {
      return false; // not printed: that would report itself
    }
  }
}
