import 'dart:convert';

import 'package:deer_bookclub_app/screens/Auth/auth_page.dart';
import 'package:deer_bookclub_app/screens/Auth/forget_password_page.dart';
import 'package:deer_bookclub_app/screens/Auth/verify_email_page.dart';
import 'package:deer_bookclub_app/services/code_cooldown.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'support/fake_backend.dart';

const email = 'reader@example.com';

http.Response refusal(int status, String code, String message) => http.Response(
    jsonEncode({'code': status, 'error_code': code, 'msg': message}), status,
    headers: {'content-type': 'application/json; charset=utf-8'});

void main() {
  late FakeBackend backend;
  late DateTime now;

  setUp(() async {
    TestWidgetsFlutterBinding.ensureInitialized();
    backend = await FakeBackend.start();
    (await SharedPreferences.getInstance()).clear();
    backend.answers['resend'] = {};
    backend.answers['recover'] = {};
    now = DateTime(2026, 12, 30, 12);
    CodeCooldown.clock = () => now;
  });
  tearDown(() => CodeCooldown.clock = DateTime.now);

  int sent(String name) => backend.calls.where((c) => c.name == name).length;

  Future<void> settle(WidgetTester t) async {
    for (var i = 0; i < 15; i++) {
      // Lets the fake server and saved settings answer in real time.
      await t.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 5)));
      await t.pump(const Duration(milliseconds: 100));
    }
  }

  Future<void> wait(WidgetTester t, int seconds) async {
    now = now.add(Duration(seconds: seconds));
    await t.pump(const Duration(seconds: 1));
  }

  Future<void> show(WidgetTester t, Widget page) async {
    t.view.physicalSize = const Size(1080, 2400);
    t.view.devicePixelRatio = 2.5;
    addTearDown(t.view.reset);
    await t.pumpWidget(MaterialApp(key: UniqueKey(), home: page));
    await settle(t);
  }

  Future<void> close(WidgetTester t) async {
    await t.pumpWidget(const SizedBox());
    await t.pump(const Duration(seconds: 5));
  }

  const page = VerifyEmailPage(email: email, type: OtpType.signup);
  final resend = find.text('Resend Code');

  testWidgets('blocked from opening, then one code per wait', (t) async {
    await CodeCooldown.start(OtpType.signup, email);
    await show(t, page);
    await t.tap(resend);
    await settle(t);
    expect(sent('resend'), 0);

    await wait(t, 61);
    expect(find.text('0:00'), findsOneWidget);
    // Fast taps before the first request has answered.
    for (var i = 0; i < 5; i++) {
      await t.tap(resend, warnIfMissed: false);
    }
    await settle(t);
    expect(sent('resend'), 1);
    expect(find.text('1:00'), findsOneWidget);
    await t.tap(resend);
    await settle(t);
    expect(sent('resend'), 1);
    await close(t);
  });

  testWidgets('reopening the page carries on the same wait', (t) async {
    await CodeCooldown.start(OtpType.signup, email);
    await show(t, page);
    await wait(t, 20);
    await close(t);
    await show(t, page);
    expect(find.text('0:40'), findsOneWidget);
    await t.tap(resend);
    await settle(t);
    expect(sent('resend'), 0);
    await close(t);
  });

  testWidgets('a failed send can be tried again', (t) async {
    backend.answers['resend'] = refusal(400, 'validation_failed', 'Nope');
    await show(t, page);
    await t.tap(resend);
    await settle(t);
    expect(find.text('Nope'), findsOneWidget);
    backend.answers['resend'] = {};
    await t.tap(resend);
    await settle(t);
    expect(sent('resend'), 2);
    expect(find.text('1:00'), findsOneWidget);
    await close(t);
  });

  testWidgets("the server's own wait is copied", (t) async {
    backend.answers['resend'] = refusal(429, 'over_email_send_rate_limit',
        'For security purposes, you can only request this after 42 seconds.');
    await show(t, page);
    await t.tap(resend);
    await settle(t);
    expect(find.text('0:42'), findsOneWidget);
    await close(t);
  });

  testWidgets('forgot password sends once, even after going back', (t) async {
    await show(t, const ForgetPassword());
    await t.enterText(find.byType(TextField), email);
    for (var i = 0; i < 2; i++) {
      await t.tap(find.text('Enter'));
      await settle(t);
      expect(find.byType(VerifyEmailPage), findsOneWidget);
      expect(sent('recover'), 1);
      await t.tap(find.text('Go Back'));
      await settle(t);
    }
    await close(t);
  });

  testWidgets('logging in unconfirmed sends once', (t) async {
    backend.answers['token'] =
        refusal(400, 'email_not_confirmed', 'Email not confirmed');
    await show(t, const AuthPage(addingAccount: true));
    final fields = find.byType(TextField);
    await t.enterText(fields.at(t.widgetList(fields).length - 2), email);
    await t.enterText(fields.last, 'secret123');
    for (var i = 0; i < 2; i++) {
      await t.testTextInput.receiveAction(TextInputAction.done);
      await settle(t);
      expect(find.byType(VerifyEmailPage), findsOneWidget);
      expect(sent('resend'), 1);
      await t.tap(find.text('Go Back'));
      await settle(t);
      await t.showKeyboard(find.byType(TextField).last);
    }
    await close(t);
  });

  testWidgets('registering again too soon sends nothing', (t) async {
    backend.answers['is_username_available'] = true;
    backend.answers['signup'] = {
      'id': myId,
      'aud': 'authenticated',
      'email': email,
      'app_metadata': {},
      'user_metadata': {},
      'identities': [
        {
          'id': '1',
          'identity_id': '1',
          'user_id': myId,
          'provider': 'email',
          'identity_data': {},
          'created_at': '2026-01-01T00:00:00Z',
          'last_sign_in_at': '2026-01-01T00:00:00Z',
        }
      ],
      'created_at': '2026-01-01T00:00:00Z',
    };
    await show(t, const AuthPage(addingAccount: true, startOnRegister: true));
    final fields = find.byType(TextField);
    await t.enterText(fields.at(0), 'reader');
    await t.enterText(fields.at(1), email);
    await t.enterText(fields.at(2), 'secret123');
    for (var i = 0; i < 2; i++) {
      await t.testTextInput.receiveAction(TextInputAction.done);
      await settle(t);
      if (i == 0) {
        // the community rules come first, and only once
        expect(sent('signup'), 0);
        await t.tap(find.text('I agree'));
        await settle(t);
      }
      expect(find.byType(VerifyEmailPage), findsOneWidget);
      expect(sent('signup'), 1);
      await t.tap(find.text('Go Back'));
      await settle(t);
      await t.showKeyboard(find.byType(TextField).last);
    }
    // Changed details can't be registered yet, and it says why.
    await t.enterText(find.byType(TextField).last, 'secret1234');
    await t.testTextInput.receiveAction(TextInputAction.done);
    await settle(t);
    expect(find.textContaining('We just sent a code'), findsOneWidget);
    expect(sent('signup'), 1);
    await close(t);
  });

  test('a clock moved back does not lock anyone out', () async {
    await CodeCooldown.start(OtpType.signup, email);
    now = now.subtract(const Duration(days: 1));
    expect(await CodeCooldown.remaining(OtpType.signup, email), Duration.zero);
  });
}
