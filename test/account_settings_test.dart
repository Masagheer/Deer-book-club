import 'dart:convert';

import 'package:deer_bookclub_app/screens/Account/account_settings.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:http/http.dart' as http;

import 'support/fake_backend.dart';

void main() {
  late FakeBackend api;
  late Map<String, dynamic> row; // the profile, as the database has it

  setUpAll(() async {
    await FakeBackend.start();
    // Fonts that finish loading during a test count as a running animation.
    GoogleFonts.breeSerif();
    GoogleFonts.figtree();
    for (final w in [500, 600, 700]) {
      GoogleFonts.figtree(fontWeight: FontWeight(w));
    }
    await GoogleFonts.pendingFonts();
  });

  setUp(() async {
    api = await FakeBackend.start();
    row = {
      'id': myId,
      'username': 'reader',
      'bio': 'Tea first',
      'gender': null,
      'avatar_url': 'pfp2',
      'interests': ['romance', 'fantasy', 'horror'],
      'goodreads_url': null,
    };
    api.answers['GET profiles'] = (_) => [row];
    api.answers['PATCH profiles'] = (body) {
      row = {...row, ...body as Map<String, dynamic>};
      return [row];
    };
  });

  Future<void> settle(WidgetTester t) async {
    for (var i = 0; i < 3; i++) {
      // the profile is also kept on the phone, which needs real time
      await t.runAsync(() => Future.delayed(const Duration(milliseconds: 20)));
      await t.pump(const Duration(milliseconds: 300));
    }
    await t.pumpAndSettle();
  }

  Future<void> open(WidgetTester t) async {
    t.view.physicalSize = const Size(390 * 3, 844 * 3);
    t.view.devicePixelRatio = 3;
    addTearDown(t.view.reset);
    await t.pumpWidget(const MaterialApp(home: AccountSettingsPage()));
    await settle(t);
  }

  Future<void> tapText(WidgetTester t, String text) async {
    final it = find.text(text).last;
    await Scrollable.maybeOf(t.element(it))
        ?.position
        .ensureVisible(t.renderObject(it), alignment: 0.5);
    await t.pumpAndSettle();
    await t.tap(it);
    await settle(t);
  }

  Iterable<dynamic> saved() => api.bodies('PATCH', 'profiles');

  testWidgets('username, bio, gender and picture', (t) async {
    await open(t);
    expect(find.text('3 picked'), findsOneWidget);
    await tapText(t, 'Profile details');
    await tapText(t, 'Save'); // nothing changed yet
    expect(saved(), isEmpty);

    await t.enterText(find.byType(TextFormField).first, 'no spaces');
    await tapText(t, 'Save');
    expect(find.text('Use only letters, numbers, "." and "_"'), findsOneWidget);
    expect(saved(), isEmpty);

    await t.enterText(find.byType(TextFormField).first, 'nora');
    await tapText(t, 'Female');
    await tapText(t, 'Save');
    expect(saved().single,
        {'username': 'nora', 'bio': 'Tea first', 'gender': 'female'});
    expect(find.text('nora'), findsOneWidget);
  });

  testWidgets('a taken username says so', (t) async {
    api.answers['PATCH profiles'] = (_) => http.Response(
        jsonEncode({'code': '23505', 'message': 'duplicate key'}), 409,
        request: http.Request('PATCH', Uri.parse('http://localhost')));
    await open(t);
    await tapText(t, 'Profile details');
    await t.enterText(find.byType(TextFormField).first, 'nora');
    await tapText(t, 'Save');
    expect(find.text('That username is already taken.'), findsOneWidget);
  });

  testWidgets('interests need three, or none', (t) async {
    await open(t);
    await tapText(t, 'Reading interests');
    await tapText(t, 'Horror');
    await tapText(t, 'Save');
    expect(saved(), isEmpty);
    await tapText(t, 'Classics');
    await tapText(t, 'Save');
    expect(saved().single, {
      'interests': ['romance', 'fantasy', 'classics']
    });
  });

  testWidgets('the Goodreads link can be added, checked and removed',
      (t) async {
    await open(t);
    expect(find.text('Not linked'), findsOneWidget);
    await tapText(t, 'Goodreads profile');
    await t.enterText(find.byType(EditableText), 'hello');
    await tapText(t, 'Save');
    expect(saved(), isEmpty);
    expect(find.textContaining('doesn\'t look like a Goodreads'), findsOneWidget);

    await t.enterText(find.byType(EditableText),
        'Check out my profile! https://www.goodreads.com/user/show/12-nora');
    await tapText(t, 'Save');
    expect(saved().single,
        {'goodreads_url': 'https://www.goodreads.com/user/show/12'});
    expect(find.text('Linked'), findsOneWidget);

    await tapText(t, 'Goodreads profile');
    await t.enterText(find.byType(EditableText), '');
    await tapText(t, 'Save');
    expect(saved().last, {'goodreads_url': null});
  });
}
