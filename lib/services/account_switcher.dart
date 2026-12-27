import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

/// Change these if your notifications table uses different names.
const _notifTable = 'notifications';
const _notifUserColumn = 'recipient_id';
const _notifReadColumn = 'is_read';

/// How long to wait for the "is this login still alive?" check.
const _checkTimeout = Duration(seconds: 4);

/// The longest a switch may take before the sheet shows an error.
const _switchTimeout = Duration(seconds: 15);

class SavedAccount {
  final String id;
  String username;
  String email;
  String? avatarUrl;
  String sessionJson;
  bool needsLogin;

  SavedAccount({
    required this.id,
    required this.username,
    required this.email,
    required this.sessionJson,
    this.avatarUrl,
    this.needsLogin = false,
  });

  Session? get session => Session.fromJson(jsonDecode(sessionJson));

  Map<String, dynamic> toJson() => {
        'id': id,
        'username': username,
        'email': email,
        'avatarUrl': avatarUrl,
        'session': sessionJson,
        'needsLogin': needsLogin,
      };

  factory SavedAccount.fromJson(Map<String, dynamic> j) => SavedAccount(
        id: j['id'] as String,
        username: j['username'] as String,
        email: j['email'] as String,
        avatarUrl: j['avatarUrl'] as String?,
        sessionJson: j['session'] as String,
        needsLogin: j['needsLogin'] as bool? ?? false,
      );
}

enum SwitchResult { ok, needsLogin, failed }

/// Remembers every account signed in on this phone and swaps between them.
///
/// The app's main Supabase client only holds ONE session. Other accounts are
/// refreshed with a throwaway client, so a stale saved login can never sign
/// out the account you're currently using.
class AccountSwitcher {
  AccountSwitcher._();
  static final instance = AccountSwitcher._();

  static const _key = 'saved_accounts_v1';
  final _storage = const FlutterSecureStorage();

  final accounts = ValueNotifier<List<SavedAccount>>(const []);
  final unread = ValueNotifier<Map<String, int>>(const {});

  late final String _url;
  late final String _anonKey;
  Future<void> _queue = Future.value();
  final _pendingSessions = <String, Future<Session?>>{};
  DateTime? _lastUnreadCheck;

  GoTrueClient get _auth => Supabase.instance.client.auth;
  String? get currentId => _auth.currentUser?.id;

  /// Unread notifications on accounts other than the active one.
  int othersUnread(Map<String, int> counts) => counts.entries
      .where((e) => e.key != currentId)
      .fold(0, (sum, e) => sum + e.value);

  /// Call once in main(), right after Supabase.initialize.
  Future<void> init({required String url, required String anonKey}) async {
    _url = url;
    _anonKey = anonKey;
    await _locked(() async => accounts.value = await _read());

    _auth.onAuthStateChange.listen(
      (data) {
        final session = data.session;
        if (session != null) _remember(session); // also keeps tokens current
      },
      onError: (Object e) => debugPrint('ACCOUNT SWITCHER AUTH: $e'),
    );

    final session = _auth.currentSession;
    // saving the login again must not hold up the first screen
    if (session != null) unawaited(_remember(session));
  }

  // Storage changes run one at a time. Never wait for the network in here: a
  // slow request would block every account switch behind it.
  Future<T> _locked<T>(Future<T> Function() job) {
    final result = _queue.then((_) => job());
    _queue = result.then((_) {}, onError: (_) {});
    return result;
  }

  Future<List<SavedAccount>> _read() async {
    try {
      final raw = await _storage.read(key: _key);
      if (raw == null) return [];
      return (jsonDecode(raw) as List)
          .map((e) => SavedAccount.fromJson(Map<String, dynamic>.from(e)))
          .toList();
    } catch (e) {
      debugPrint('ACCOUNT SWITCHER READ: $e');
      return [];
    }
  }

  Future<void> _write(List<SavedAccount> list) async {
    await _storage.write(
        key: _key, value: jsonEncode(list.map((a) => a.toJson()).toList()));
    accounts.value = List.of(list);
  }

  Future<void> _remember(Session session) async {
    final user = session.user;
    await _locked(() async {
      final list = List.of(accounts.value);
      final i = list.indexWhere((a) => a.id == user.id);
      if (i == -1) {
        list.add(SavedAccount(
          id: user.id,
          username: user.email?.split('@').first ?? 'Reader',
          email: user.email ?? '',
          sessionJson: jsonEncode(session.toJson()),
        ));
      } else {
        list[i].sessionJson = jsonEncode(session.toJson());
        list[i].needsLogin = false;
      }
      await _write(list);
    });
    unawaited(syncCurrentProfile());
  }

  /// Keeps the name and picture shown in the sheet up to date.
  Future<void> syncCurrentProfile() async {
    final id = currentId;
    if (id == null) return;
    try {
      final profile = await Supabase.instance.client
          .from('profiles')
          .select('username, avatar_url')
          .eq('id', id)
          .maybeSingle();
      if (profile == null) return;
      await _locked(() async {
        final list = List.of(accounts.value);
        final i = list.indexWhere((a) => a.id == id);
        if (i == -1) return;
        list[i].username = profile['username'] as String? ?? list[i].username;
        list[i].avatarUrl = profile['avatar_url'] as String?;
        await _write(list);
      });
    } catch (e) {
      debugPrint('ACCOUNT SWITCHER PROFILE: $e'); // offline: keep what we have
    }
  }

  /// A usable session for a saved account that is NOT the active one.
  ///
  /// Callers asking for the same account share one request, because a refresh
  /// token is single use.
  Future<Session?> _freshSession(String id) =>
      _pendingSessions[id] ??= _loadSession(id).whenComplete(() {
        _pendingSessions.remove(id);
      });

  Future<Session?> _loadSession(String id) async {
    final i = accounts.value.indexWhere((a) => a.id == id);
    if (i == -1 || accounts.value[i].needsLogin) return null;

    final saved = accounts.value[i].session;
    if (saved == null) return null;
    final expiresAt = saved.expiresAt ?? 0;
    final soon = DateTime.now()
            .add(const Duration(minutes: 5))
            .millisecondsSinceEpoch ~/
        1000;
    final temp = SupabaseClient(
      _url,
      _anonKey,
      authOptions: const AuthClientOptions(
        autoRefreshToken: false,
        authFlowType: AuthFlowType.implicit,
      ),
    );
    try {
      if (expiresAt > soon) {
        // ask the server: this login may have been ended or deleted
        try {
          await temp.auth.getUser(saved.accessToken).timeout(_checkTimeout);
        } on AuthRetryableFetchException catch (e) {
          debugPrint('ACCOUNT SWITCHER CHECK SKIPPED: $e');
        } on TimeoutException catch (e) {
          debugPrint('ACCOUNT SWITCHER CHECK SKIPPED: $e');
        }
        return saved; // no answer: the saved login hasn't expired, so use it
      }
      final response = await temp.auth.setSession(saved.refreshToken!);
      final fresh = response.session!;
      await _update(id, (a) => a.sessionJson = jsonEncode(fresh.toJson()));
      return fresh;
    } on AuthRetryableFetchException {
      rethrow; // network trouble, the saved login is still fine
    } on AuthException catch (e) {
      debugPrint('ACCOUNT SWITCHER REFRESH: $e');
      await _update(id, (a) => a.needsLogin = true);
      return null;
    } finally {
      await temp.dispose();
    }
  }

  /// Changes one saved account, unless it was removed in the meantime.
  Future<void> _update(String id, void Function(SavedAccount) change) =>
      _locked(() async {
        final list = List.of(accounts.value);
        final i = list.indexWhere((a) => a.id == id);
        if (i == -1) return;
        change(list[i]);
        await _write(list);
      });

  Future<SwitchResult> switchTo(String id) async {
    try {
      final current = _auth.currentSession;
      if (current != null) await _remember(current);

      // A refresh that finishes after the timeout still saves its new tokens.
      final target = await _freshSession(id).timeout(_switchTimeout);
      if (target == null) return SwitchResult.needsLogin;

      await _auth.recoverSession(jsonEncode(target.toJson()));
      unawaited(syncCurrentProfile()); // already switched, don't wait for it
      return SwitchResult.ok;
    } catch (e) {
      debugPrint('ACCOUNT SWITCH FAILED: $e');
      return SwitchResult.failed;
    }
  }

  /// Signs out the active account and forgets it.
  Future<void> signOutCurrent() async {
    final id = currentId;
    try {
      await _auth.signOut(scope: SignOutScope.local);
    } catch (e) {
      debugPrint('SIGN OUT: $e');
    }
    if (id == null) return;
    await _locked(() async {
      await _write(accounts.value.where((a) => a.id != id).toList());
      unread.value = Map.of(unread.value)..remove(id);
    });
  }

  /// Removes a saved profile from this phone only.
  Future<void> forget(String id) => _locked(() async {
        await _write(accounts.value.where((a) => a.id != id).toList());
        unread.value = Map.of(unread.value)..remove(id);
      });

  Future<void> refreshUnread({bool force = false}) async {
    await null; // never update listeners while a widget is still building
    final last = _lastUnreadCheck;
    if (!force &&
        last != null &&
        DateTime.now().difference(last) < const Duration(minutes: 1)) {
      return;
    }
    _lastUnreadCheck = DateTime.now();

    final counts = Map<String, int>.of(unread.value);
    for (final account in List.of(accounts.value)) {
      SupabaseClient? temp;
      try {
        final SupabaseClient client;
        if (account.id == currentId) {
          client = Supabase.instance.client;
        } else {
          final session = await _freshSession(account.id);
          if (session == null) continue;
          client = temp = SupabaseClient(_url, _anonKey,
              accessToken: () async => session.accessToken);
        }
        final rows = await client
            .from(_notifTable)
            .select('id')
            .eq(_notifUserColumn, account.id)
            .eq(_notifReadColumn, false);
        counts[account.id] = (rows as List).length;
      } catch (e) {
        debugPrint('UNREAD CHECK: $e');
      } finally {
        await temp?.dispose();
      }
    }
    // skip profiles that were removed while we were counting
    final ids = accounts.value.map((a) => a.id).toSet();
    unread.value = counts..removeWhere((id, _) => !ids.contains(id));
  }
}