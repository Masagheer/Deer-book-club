import 'package:deer_bookclub_app/screens/bookclub/bookclub_settings_page.dart';
import 'package:deer_bookclub_app/screens/bookclub/club_settings_pages.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';

import 'support/fake_backend.dart';

const clubId = '00000000-0000-0000-0000-0000000000c1';

void main() {
  late FakeBackend api;
  late Map<String, dynamic> row; // the club, as the database has it
  late int changes;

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
    changes = 0;
    row = {
      'id': clubId,
      'name': 'Moonlit Readers',
      'bio': 'Slow reads and strong tea',
      'image_url': null,
      'rules_enabled': true,
      'rules': ['Be kind and respectful'],
      'is_private': true,
      'approval_required': true,
      'interests': <String>[],
      'language': null,
      'country': null,
    };
    api.answers['GET bookclubs'] = (_) => [row];
    api.answers['PATCH bookclubs'] = (body) {
      row = {...row, ...body as Map<String, dynamic>};
      return [row];
    };
  });

  Future<void> settle(WidgetTester t) async {
    await t.pumpAndSettle();
    await t.pump(const Duration(milliseconds: 300)); // entrance delay
    await t.pumpAndSettle();
  }

  Future<void> open(WidgetTester t) async {
    t.view.physicalSize = const Size(390 * 3, 844 * 3);
    t.view.devicePixelRatio = 3;
    addTearDown(t.view.reset);
    await t.pumpWidget(MaterialApp(
        home: BookclubSettingsPage(
            bookclubId: clubId, onChanged: () => changes++)));
    await settle(t);
  }

  Future<void> tapText(WidgetTester t, String text) async {
    await Scrollable.maybeOf(t.element(find.text(text).last))
        ?.position
        .ensureVisible(t.renderObject(find.text(text).last), alignment: 0.5);
    await t.pumpAndSettle();
    await t.tap(find.text(text).last);
    await settle(t);
  }

  Iterable<dynamic> saved() => api.bodies('PATCH', 'bookclubs');

  testWidgets('language and region can be changed on a private club',
      (t) async {
    await open(t);
    expect(find.text('No language yet, Worldwide'), findsOneWidget);
    await tapText(t, 'Language, region and interests');
    expect(find.text('Your bookclub is private'), findsOneWidget);
    await tapText(t, 'Save'); // nothing changed yet
    expect(saved(), isEmpty);

    await tapText(t, 'Choose');
    await tapText(t, 'Arabic');
    await tapText(t, 'Worldwide');
    await t.enterText(find.byType(TextField), 'Bahr');
    await t.pumpAndSettle();
    await tapText(t, 'Bahrain');
    await tapText(t, 'Fantasy');
    await tapText(t, 'Save');

    expect(saved().single, {
      'language': 'ar',
      'country': 'BH',
      'interests': ['fantasy'],
    });
    expect(find.text('Arabic, Bahrain, 1 interest'), findsOneWidget);
    expect(changes, 1);
  });

  testWidgets('going public saves, then asks what the club is about',
      (t) async {
    await open(t);
    await tapText(t, 'Privacy');
    await tapText(t, 'Public');
    await tapText(t, 'Open to everyone');
    await tapText(t, 'Save');
    expect(saved().single, {'is_private': false, 'approval_required': false});
    expect(find.byType(DiscoverySettingsPage), findsOneWidget);
    await tapText(t, 'Go Back');
    expect(find.text('Public, open to everyone'), findsOneWidget);
  });

  testWidgets('name and tagline', (t) async {
    await open(t);
    await tapText(t, 'Picture, name and tagline');
    await t.enterText(find.byType(TextFormField).first, '');
    await tapText(t, 'Save');
    expect(saved(), isEmpty);
    expect(find.text('Bookclub name must not be empty'), findsOneWidget);
    await t.enterText(find.byType(TextFormField).first, 'Sunlit Readers');
    await tapText(t, 'Save');
    expect(saved().single,
        {'name': 'Sunlit Readers', 'bio': 'Slow reads and strong tea'});
    expect(find.text('Sunlit Readers'), findsWidgets);
  });

  testWidgets('rules can be added, and turned off without losing them',
      (t) async {
    await open(t);
    await tapText(t, 'House rules');
    await tapText(t, 'No spoilers without a warning');
    await tapText(t, 'Save');
    expect(saved().last, {
      'rules_enabled': true,
      'rules': ['Be kind and respectful', 'No spoilers without a warning'],
    });
    expect(find.text('2 rules'), findsOneWidget);

    await tapText(t, 'House rules');
    await t.tap(find.byType(Switch));
    await settle(t);
    await tapText(t, 'Save');
    expect(saved().last['rules_enabled'], false);
    expect(saved().last['rules'], hasLength(2));
    expect(find.text('Off'), findsOneWidget);
  });

  testWidgets('leaving with unsaved changes asks first', (t) async {
    await open(t);
    await tapText(t, 'Privacy');
    await tapText(t, 'Public');
    await tapText(t, 'Go Back');
    expect(find.text('Leave without saving?'), findsOneWidget);
    await tapText(t, 'Keep editing');
    expect(find.byType(PrivacySettingsPage), findsOneWidget);
    await tapText(t, 'Go Back');
    await tapText(t, 'Leave without saving');
    expect(find.byType(PrivacySettingsPage), findsNothing);
    expect(saved(), isEmpty);
    expect(changes, 0);
  });

  testWidgets('links and past books have their own pages', (t) async {
    api.answers['GET bookclub_social_links'] = [
      {'id': 'l1', 'url': 'https://discord.gg/moon', 'label': null, 'position': 0}
    ];
    await open(t);
    expect(find.text('1 link'), findsOneWidget);
    await tapText(t, 'Social media links');
    expect(find.text('Add another link'), findsOneWidget);
    await tapText(t, 'Go Back');
    await tapText(t, 'Past books');
    expect(find.text('Add a book'), findsOneWidget);
  });
}
