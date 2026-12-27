import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:deer_bookclub_app/services/account_switcher.dart';
import 'package:flutter/services.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

String _b64(Object o) =>
    base64Url.encode(utf8.encode(jsonEncode(o))).replaceAll('=', '');

Map<String, dynamic> _session(String id,
    {Duration life = const Duration(hours: 1)}) {
  final now = DateTime.now();
  final exp = now.add(life).millisecondsSinceEpoch ~/ 1000;
  final iat = now.millisecondsSinceEpoch ~/ 1000;
  return {
    'access_token':
        '${_b64({'alg': 'HS256', 'typ': 'JWT'})}.${_b64({'sub': id, 'exp': exp, 'iat': iat})}.${_b64('sig')}',
    'refresh_token': 'refresh-$id',
    'token_type': 'bearer',
    'expires_in': life.inSeconds,
    'expires_at': exp,
    'user': _user(id),
  };
}

Map<String, dynamic> _user(String id) => {
      'id': id,
      'aud': 'authenticated',
      'email': '$id@example.com',
      'app_metadata': <String, dynamic>{},
      'user_metadata': <String, dynamic>{},
      'created_at': '2026-01-01T00:00:00Z',
    };

Map<String, dynamic> _saved(String id, {Duration? life}) => {
      'id': id,
      'username': id,
      'email': '$id@example.com',
      'avatarUrl': null,
      'session': jsonEncode(
          life == null ? _session(id) : _session(id, life: life)),
      'needsLogin': false,
    };

/// What the fake server does with `GET /auth/v1/user`.
enum UserEndpoint { ok, dropped, hangs, deleted }

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  HttpOverrides.global = null; // the fake server below is a real local one

  late HttpServer server;
  final switcher = AccountSwitcher.instance;
  var userEndpoint = UserEndpoint.ok;
  var refreshes = 0;
  final notificationQueries = <Map<String, String>>[];

  Future<void> handle(HttpRequest request) async {
    final path = request.uri.path;
    final response = request.response;
    response.headers.contentType = ContentType.json;
    if (path == '/auth/v1/user') {
      switch (userEndpoint) {
        case UserEndpoint.ok:
          response.write(jsonEncode(_user('any')));
        case UserEndpoint.dropped:
          (await response.detachSocket(writeHeaders: false)).destroy();
          return;
        case UserEndpoint.hangs:
          return; // never answers
        case UserEndpoint.deleted:
          response.statusCode = 403;
          response.write(jsonEncode(
              {'error_code': 'user_not_found', 'msg': 'User not found'}));
      }
    } else if (path == '/auth/v1/token') {
      refreshes++;
      final body = jsonDecode(await utf8.decoder.bind(request).join()) as Map;
      final id = (body['refresh_token'] as String).split('-').last;
      await Future<void>.delayed(const Duration(milliseconds: 200));
      response.write(jsonEncode(_session(id)));
    } else if (path == '/rest/v1/notifications') {
      notificationQueries.add(request.uri.queryParameters);
      response.write(jsonEncode([
        {'id': 'n1'},
        {'id': 'n2'},
      ]));
    } else {
      response.write('[]');
    }
    await response.close();
  }

  setUpAll(() async {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(
            const MethodChannel('com.llfbandit.app_links/messages'),
            (_) async => null);
    SharedPreferences.setMockInitialValues({});
    FlutterSecureStorage.setMockInitialValues({
      'saved_accounts_v1': jsonEncode([
        _saved('alice'),
        _saved('bob'),
        _saved('carol', life: const Duration(hours: -1)),
        _saved('dave'),
      ]),
    });
    server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
    server.listen(handle);
    final url = 'http://127.0.0.1:${server.port}';
    await Supabase.initialize(
      url: url,
      publishableKey: 'key',
      authOptions: const FlutterAuthClientOptions(detectSessionInUri: false),
    );
    await switcher.init(url: url, anonKey: 'key');
  });

  setUp(() async {
    userEndpoint = UserEndpoint.ok;
    refreshes = 0;
    notificationQueries.clear();
    await Supabase.instance.client.auth
        .recoverSession(jsonEncode(_session('alice')));
  });

  tearDownAll(() => server.close(force: true));

  test('switches when the connection drops during the login check', () async {
    userEndpoint = UserEndpoint.dropped;
    expect(await switcher.switchTo('bob'), SwitchResult.ok);
    expect(switcher.currentId, 'bob');
  });

  test('a stalled unread check does not block switching', () async {
    userEndpoint = UserEndpoint.hangs;
    unawaited(switcher.refreshUnread(force: true));
    await Future<void>.delayed(const Duration(milliseconds: 200));

    final watch = Stopwatch()..start();
    expect(await switcher.switchTo('bob'), SwitchResult.ok);
    expect(switcher.currentId, 'bob');
    expect(watch.elapsed, lessThan(const Duration(seconds: 8)));
  });

  test('an expired login is refreshed only once when asked for twice',
      () async {
    final unread = switcher.refreshUnread(force: true);
    expect(await switcher.switchTo('carol'), SwitchResult.ok);
    await unread;
    expect(switcher.currentId, 'carol');
    expect(refreshes, 1);
  });

  test('unread check asks for the recipient_id column', () async {
    await switcher.refreshUnread(force: true);
    expect(notificationQueries, isNotEmpty);
    for (final query in notificationQueries) {
      expect(query.keys, contains('recipient_id'));
      expect(query.keys, isNot(contains('user_id')));
    }
    expect(switcher.unread.value['bob'], 2);
  });

  test('a deleted account asks for a login and can be removed', () async {
    userEndpoint = UserEndpoint.deleted;
    expect(await switcher.switchTo('dave'), SwitchResult.needsLogin);
    expect(switcher.currentId, 'alice');
    expect(switcher.accounts.value.singleWhere((a) => a.id == 'dave').needsLogin,
        isTrue);

    await switcher.forget('dave');
    expect(switcher.accounts.value.any((a) => a.id == 'dave'), isFalse);
  });
}
