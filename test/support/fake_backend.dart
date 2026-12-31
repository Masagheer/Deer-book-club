import 'dart:convert';

import 'package:deer_bookclub_app/services/network_guard.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

const myId = '00000000-0000-0000-0000-00000000000a';

/// Stands in for Supabase: remembers every call and answers with whatever the
/// test put in [answers] (table or function name -> JSON).
class FakeBackend {
  final calls = <({String method, String name, dynamic body})>[];
  final answers = <String, dynamic>{};

  /// For a table whose answer depends on the filters in the request.
  final query = <String, dynamic Function(Map<String, String>)>{};

  Iterable<dynamic> bodies(String method, String name) => calls
      .where((c) => c.method == method && c.name == name)
      .map((c) => c.body);

  Future<http.Response> _handle(http.Request req) async {
    final name = req.url.pathSegments.last;
    final file = req.headers['content-type']?.startsWith('multipart/') == true;
    final body = file || req.body.isEmpty ? null : jsonDecode(req.body);
    calls.add((method: req.method, name: name, body: body));

    dynamic answer = query[name]?.call(req.url.queryParameters) ??
        answers['${req.method} $name'] ?? answers[name] ?? [];
    if (answer is Function) answer = answer(body);
    if (answer is http.Response) return answer; // a refusal
    // .single() / .maybeSingle() after a write ask for one object
    final one = (req.headers['Accept'] ?? '').contains('pgrst.object');
    if (one && answer is List) answer = answer.first;
    return http.Response(jsonEncode(answer), 200,
        headers: {'content-type': 'application/json; charset=utf-8'},
        request: req);
  }

  static final instance = FakeBackend._();
  FakeBackend._();
  static bool _ready = false;

  /// Starts Supabase once with a signed-in user, and clears the last test.
  static Future<FakeBackend> start() async {
    instance.calls.clear();
    instance.answers.clear();
    instance.query.clear();
    NetworkGuard.debugOnline = true;
    if (_ready) return instance;
    _ready = true;
    SharedPreferences.setMockInitialValues({});
    String part(Map m) =>
        base64Url.encode(utf8.encode(jsonEncode(m))).replaceAll('=', '');
    const exp = 4102444800; // 2100
    final token = '${part({'alg': 'HS256', 'typ': 'JWT'})}.'
        '${part({'sub': myId, 'exp': exp, 'role': 'authenticated'})}.c2ln';
    await Supabase.initialize(
      url: 'http://localhost',
      publishableKey: 'test',
      httpClient: MockClient(instance._handle),
      authOptions: const FlutterAuthClientOptions(
          localStorage: EmptyLocalStorage(),
          autoRefreshToken: false,
          detectSessionInUri: false),
    );
    await Supabase.instance.client.auth.recoverSession(jsonEncode({
      'access_token': token,
      'token_type': 'bearer',
      'refresh_token': 'r',
      'expires_in': 3600,
      'expires_at': exp,
      'user': {
        'id': myId,
        'aud': 'authenticated',
        'role': 'authenticated',
        'app_metadata': {},
        'user_metadata': {'username': 'reader'},
        'created_at': '2026-01-01T00:00:00Z',
      },
    }));
    return instance;
  }
}
