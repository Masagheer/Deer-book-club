import 'dart:convert';

import 'package:deer_bookclub_app/screens/Auth/choose_username_page.dart';
import 'package:deer_bookclub_app/screens/Onboarding/profile_setup_page.dart';
import 'package:deer_bookclub_app/services/auth_social_service.dart';
import 'package:deer_bookclub_app/services/safety_service.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:http/http.dart' as http;
import 'package:supabase_flutter/supabase_flutter.dart';

import 'support/fake_backend.dart';

void main() {
  group('which buttons show', () {
    ({bool google, bool apple}) on(TargetPlatform p,
            {String web = 'w', String ios = 'i', bool apple = true}) =>
        socialSignInFor(p, webClientId: web, iosClientId: ios, appleReady: apple);

    test('Android: Google once its id is filled in, never Apple', () {
      expect(on(TargetPlatform.android), (google: true, apple: false));
      expect(on(TargetPlatform.android, web: ''), (google: false, apple: false));
    });

    test('iPhone: Google only next to Apple', () {
      expect(on(TargetPlatform.iOS), (google: true, apple: true));
      expect(on(TargetPlatform.iOS, apple: false), (google: false, apple: false));
      expect(on(TargetPlatform.iOS, ios: ''), (google: false, apple: true));
    });
  });

  group('picking a username', () {
    late FakeBackend api;
    late Map<String, dynamic> meta;

    setUpAll(() async {
      await FakeBackend.start();
      GoogleFonts.breeSerif();
      for (final w in [400, 500, 600, 700]) {
        GoogleFonts.figtree(fontWeight: FontWeight(w));
      }
      await GoogleFonts.pendingFonts();
    });

    Map<String, dynamic> user() => {
          'id': myId,
          'aud': 'authenticated',
          'role': 'authenticated',
          'app_metadata': {'provider': 'google', 'providers': ['google']},
          'user_metadata': meta,
          'created_at': '2026-01-01T00:00:00Z',
        };

    setUp(() async {
      api = await FakeBackend.start();
      meta = {'full_name': 'Nora Lind', 'email': 'nora@example.com'};
      api.answers['PUT user'] = (body) {
        meta = {...meta, ...(body as Map)['data'] as Map};
        return user();
      };
      api.answers['PATCH profiles'] = [];
      api.answers['is_username_available'] =
          (body) => (body as Map)['p_username'] != 'taken';
      api.answers['filter_available_usernames'] =
          (body) => (body as Map)['p_candidates'];
      // Someone who just came in through Google.
      final session = Supabase.instance.client.auth.currentSession!.toJson();
      await Supabase.instance.client.auth
          .recoverSession(jsonEncode({...session, 'user': user()}));
    });

    Future<void> settle(WidgetTester t) async {
      for (var i = 0; i < 8; i++) {
        await t.runAsync(() => Future.delayed(const Duration(milliseconds: 10)));
        await t.pump(const Duration(milliseconds: 300));
      }
    }

    Future<void> open(WidgetTester t) async {
      t.view.physicalSize = const Size(390 * 3, 844 * 3);
      t.view.devicePixelRatio = 3;
      addTearDown(t.view.reset);
      await t.pumpWidget(
          MaterialApp(key: UniqueKey(), home: const ChooseUsernamePage()));
      await settle(t);
    }

    Future<void> close(WidgetTester t) async {
      await t.pumpWidget(const SizedBox());
      await t.pump(const Duration(seconds: 5));
    }

    testWidgets('a suggestion, the rules, then profile setup', (t) async {
      expect(SocialAuthService.needsUsername, isTrue);
      await open(t);
      await t.tap(find.text('@nora_reads'));
      await settle(t);
      await t.tap(find.text('Continue'));
      await settle(t);
      expect(api.bodies('PATCH', 'profiles'), isEmpty); // not agreed yet

      await t.tap(find.text('I agree'));
      await settle(t);
      expect(api.bodies('PATCH', 'profiles').single, {'username': 'nora_reads'});
      expect(meta['username'], 'nora_reads');
      expect(meta['terms_version'], SafetyService.termsVersion);
      expect(SocialAuthService.needsUsername, isFalse);
      expect(find.byType(ProfileSetupPage), findsOneWidget);
      await close(t);
    });

    testWidgets('taken, while typing and when saving', (t) async {
      await open(t);
      await t.enterText(find.byType(TextField), 'taken');
      await settle(t);
      expect(find.text('Username already taken'), findsOneWidget);

      api.answers['PATCH profiles'] = (_) => http.Response(
          jsonEncode({'code': '23505', 'message': 'duplicate key'}), 409,
          request: http.Request('PATCH', Uri()));
      await t.enterText(find.byType(TextField), 'quick');
      await t.tap(find.text('Continue'));
      await settle(t);
      await t.tap(find.text('I agree'));
      await settle(t);
      expect(find.text('Username already taken'), findsOneWidget);
      expect(SocialAuthService.needsUsername, isTrue);
      await close(t);
    });
  });
}
