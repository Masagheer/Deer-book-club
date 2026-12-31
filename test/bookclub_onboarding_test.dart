import 'package:deer_bookclub_app/models/club_draft.dart';
import 'package:deer_bookclub_app/screens/Onboarding/bookclub/club_access_page.dart';
import 'package:deer_bookclub_app/screens/Onboarding/bookclub/club_basics_page.dart';
import 'package:deer_bookclub_app/screens/Onboarding/bookclub/club_discovery_page.dart';
import 'package:deer_bookclub_app/screens/Onboarding/bookclub/club_rules_page.dart';
import 'package:deer_bookclub_app/screens/Onboarding/bookclub/club_ready_page.dart';
import 'package:deer_bookclub_app/screens/Onboarding/bookclub/club_socials_page.dart';
import 'package:deer_bookclub_app/screens/Onboarding/bookclub/create_club_flow.dart';
import 'package:deer_bookclub_app/screens/Onboarding/bookclub/join_bookclub_page.dart';
import 'package:deer_bookclub_app/screens/Onboarding/welcome_page.dart';
import 'package:deer_bookclub_app/screens/bookclub/club_settings_pages.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support/fake_backend.dart';

const clubId = '00000000-0000-0000-0000-0000000000c1';

Map<String, dynamic> club({bool approval = true}) => {
      'id': clubId,
      'name': 'Moonlit Readers',
      'member_count': 3,
      'is_private': false,
      'approval_required': approval,
      'interests': ['romance'],
      'is_member': false,
      'request_status': null,
    };

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late FakeBackend api;
  setUp(() async => api = await FakeBackend.start());

  Future<void> show(WidgetTester t, Widget page) async {
    t.view.physicalSize = const Size(390 * 3, 844 * 3);
    t.view.devicePixelRatio = 3;
    addTearDown(t.view.reset);
    await t.pumpWidget(MaterialApp(home: page));
    await t.pumpAndSettle();
  }

  Future<void> tapText(WidgetTester t, String text) async {
    await t.ensureVisible(find.text(text).last);
    await t.tap(find.text(text).last);
    await t.pumpAndSettle();
    await t.pump(const Duration(milliseconds: 300)); // entrance delay
    await t.pumpAndSettle();
  }

  ClubDraft made() => ClubDraft()
    ..id = clubId
    ..name = 'Moonlit Readers';

  test('private clubs skip the discovery step', () {
    final d = ClubDraft();
    expect(d.total, 7);
    d.access = const ClubAccess(isPrivate: false, approvalRequired: true);
    expect(d.total, 8);
    expect(d.number(ClubStep.discovery), 4);
    d.access = const ClubAccess(isPrivate: true, approvalRequired: true);
    expect(d.number(ClubStep.rules), 4);
  });

  testWidgets('welcome greets by name and opens each path', (t) async {
    await show(t, const WelcomePage());
    expect(find.text('Welcome, reader!'), findsOneWidget);
    await tapText(t, 'Create a bookclub');
    expect(find.byType(ClubBasicsPage), findsOneWidget);
    await tapText(t, 'Go Back');
    await tapText(t, 'Join a bookclub');
    expect(find.byType(JoinBookclubPage), findsOneWidget);
  });

  testWidgets('step 1 needs a name, and going back edits the same club',
      (t) async {
    api.answers['bookclubs'] = [
      {'id': clubId}
    ];
    await show(t, ClubBasicsPage(draft: ClubDraft()));
    await tapText(t, 'Continue');
    expect(find.text('Bookclub name must not be empty'), findsOneWidget);
    expect(api.calls, isEmpty);

    await t.enterText(find.byType(TextFormField), 'Moonlit Readers');
    await tapText(t, 'Continue');
    expect(find.byType(ClubSocialsPage), findsOneWidget);
    expect(api.bodies('POST', 'bookclubs').single,
        containsPair('is_private', true));

    await tapText(t, 'Go Back');
    await tapText(t, 'Continue');
    expect(api.bodies('POST', 'bookclubs').length, 1); // not a second club
    expect(api.bodies('PATCH', 'bookclubs').length, 1);
  });

  group('creating from inside the app', () {
    bool? made;
    Future<void> open(WidgetTester t) async {
      made = null;
      api.answers['bookclubs'] = [
        {'id': clubId}
      ];
      await show(
          t,
          Scaffold(
            body: Builder(
              builder: (context) => TextButton(
                onPressed: () async => made = await openCreateClub(context),
                child: const Text('open'),
              ),
            ),
          ));
      await tapText(t, 'open');
      expect(find.byType(ClubBasicsPage), findsOneWidget);
    }

    testWidgets('leaving before step 1 is saved makes nothing', (t) async {
      await open(t);
      await tapText(t, 'Go Back');
      expect(made, isFalse);
      expect(api.calls, isEmpty);
      expect(find.byType(SnackBar), findsNothing);
    });

    testWidgets('leaving halfway says where the club is', (t) async {
      await open(t);
      await t.enterText(find.byType(TextFormField), 'Moonlit Readers');
      await tapText(t, 'Continue');
      await tapText(t, 'Go Back');
      await t.tap(find.text('Go Back').last);
      await t.pump(const Duration(milliseconds: 500));
      await t.pump(const Duration(milliseconds: 500));
      expect(made, isTrue);
      expect(find.textContaining('saved in your bookclubs'), findsOneWidget);
      await t.pumpAndSettle(const Duration(seconds: 5));
    });

    testWidgets('goes through every step to the ready page', (t) async {
      await open(t);
      await t.enterText(find.byType(TextFormField), 'Moonlit Readers');
      await tapText(t, 'Continue');
      await tapText(t, 'Skip for now');
      await tapText(t, 'Continue without links');
      await tapText(t, 'Private');
      await tapText(t, 'Continue'); // access
      await tapText(t, 'Continue'); // rules
      await tapText(t, 'Continue'); // past books
      await tapText(t, 'Continue'); // link
      await tapText(t, 'Finish');
      expect(find.byType(ClubReadyPage), findsOneWidget);
      expect(api.bodies('POST', 'bookclubs').length, 1);
    });
  });

  testWidgets('skipping social media asks first', (t) async {
    await show(t, ClubSocialsPage(draft: made()));
    await tapText(t, 'Skip for now');
    expect(find.textContaining('Are you sure?'), findsOneWidget);
    await tapText(t, 'Continue without links');
    expect(find.byType(ClubAccessPage), findsOneWidget);
  });

  testWidgets('adding a link closes the popup and shows it on the page',
      (t) async {
    final links = <Map<String, dynamic>>[];
    api.answers['GET bookclub_social_links'] = (_) => links;
    api.answers['POST bookclub_social_links'] = (body) {
      links.add({'id': 'l1', 'position': 0, ...body as Map<String, dynamic>});
      return [];
    };
    await show(t, ClubSocialsPage(draft: made()));
    await tapText(t, 'Make a Discord server');
    await tapText(t, 'Paste my Discord link');
    await t.enterText(find.byType(TextField).last, 'https://discord.gg/moon');
    await t.pumpAndSettle();
    await tapText(t, 'Save link');
    expect(find.byType(BottomSheet), findsNothing);
    expect(find.text('1 link'), findsOneWidget);
    expect(find.text('Continue'), findsOneWidget);
  });

  testWidgets('the public notice follows open or approval', (t) async {
    api.answers['bookclubs'] = [
      {'id': clubId}
    ];
    await show(t, ClubAccessPage(draft: made()));
    await tapText(t, 'Continue'); // nothing chosen yet
    expect(api.calls, isEmpty);
    await tapText(t, 'Public');
    expect(find.textContaining('see its page and join it'), findsOneWidget);
    await tapText(t, 'Approval required');
    expect(find.textContaining('ask to join'), findsOneWidget);
    await tapText(t, 'Continue');
    expect(api.bodies('PATCH', 'bookclubs').single,
        {'is_private': false, 'approval_required': true});
    expect(find.byType(ClubDiscoveryPage), findsOneWidget);
  });

  testWidgets('a private club goes from access straight to rules', (t) async {
    api.answers['bookclubs'] = [
      {'id': clubId}
    ];
    await show(t, ClubAccessPage(draft: made()));
    await tapText(t, 'Private');
    await tapText(t, 'Continue');
    expect(find.byType(ClubRulesPage), findsOneWidget);
  });

  testWidgets('rules are saved without empty ones', (t) async {
    api.answers['bookclubs'] = [
      {'id': clubId}
    ];
    final d = made()
      ..access = const ClubAccess(isPrivate: true, approvalRequired: true);
    await show(t, ClubRulesPage(draft: d));
    await tapText(t, 'Be kind and respectful');
    await tapText(t, '+ Add a rule');
    await tapText(t, 'Continue');
    expect(api.bodies('PATCH', 'bookclubs').single, {
      'rules_enabled': true,
      'rules': ['Be kind and respectful'],
    });
  });

  testWidgets('asking to join sends the message', (t) async {
    api.answers['find_bookclubs'] = [club()];
    api.answers['join_bookclub'] = 'pending';
    await show(t, const JoinBookclubPage());
    await t.enterText(find.byType(TextField), 'moon');
    await t.pump(const Duration(milliseconds: 400));
    await t.pumpAndSettle();
    await tapText(t, 'Moonlit Readers');
    await t.enterText(find.byType(TextField), 'Hi there');
    await tapText(t, 'Request to join');
    expect(api.bodies('POST', 'join_bookclub').single,
        {'p_bookclub_id': clubId, 'p_message': 'Hi there'});
    expect(find.text('Request sent'), findsOneWidget);
  });

  testWidgets('open clubs show Join and no message box', (t) async {
    api.answers['find_bookclubs'] = [club(approval: false)];
    await show(t, const JoinBookclubPage());
    await t.enterText(find.byType(TextField), 'moon');
    await t.pump(const Duration(milliseconds: 400));
    await t.pumpAndSettle();
    await tapText(t, 'Moonlit Readers');
    expect(find.text('Join bookclub'), findsOneWidget);
    expect(find.byType(TextField), findsNothing);
  });

  testWidgets('add by username turns Add into Member', (t) async {
    api.answers['search_readers'] = [
      {'id': 'u1', 'username': 'nora', 'state': 'none', 'shared': 2},
      {'id': 'u2', 'username': 'leila', 'state': 'member', 'shared': 0},
    ];
    api.answers['add_bookclub_member'] = 'added';
    await show(t, const AddMembersPage(clubId: clubId));
    expect(find.text('Suggested readers'), findsOneWidget);
    expect(find.text('2 interests in common'), findsOneWidget);
    await tapText(t, 'Add');
    expect(api.bodies('POST', 'add_bookclub_member').single,
        {'p_bookclub_id': clubId, 'p_user_id': 'u1'});
    expect(find.text('Member'), findsNWidgets(2));
  });
}
