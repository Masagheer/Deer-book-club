import 'package:deer_bookclub_app/screens/Account/blocked_people_page.dart';
import 'package:deer_bookclub_app/screens/Auth/privacy_policy_sheet.dart';
import 'package:deer_bookclub_app/screens/epub/reader/comments/comment_models.dart';
import 'package:deer_bookclub_app/screens/epub/reader/comments/comment_sheet.dart';
import 'package:deer_bookclub_app/screens/epub/reader/models/reader_settings.dart';
import 'package:deer_bookclub_app/screens/public_profile_page.dart';
import 'package:deer_bookclub_app/services/safety_service.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';

import 'support/fake_backend.dart';

const bob = '00000000-0000-0000-0000-00000000000b';

const _palette = ReaderPalette(
  background: Colors.white,
  bar: Colors.white,
  text: Colors.black,
  muted: Colors.grey,
  track: Colors.black12,
);

void main() {
  late FakeBackend backend;
  setUp(() async {
    backend = await FakeBackend.start();
    SafetyService.blockedIds.value = {};
  });

  /// A page with one button that runs [onTap].
  Future<void> open(WidgetTester t, void Function(BuildContext) onTap) async {
    t.view.physicalSize = const Size(1080, 2200);
    t.view.devicePixelRatio = 3;
    addTearDown(t.view.reset);
    await t.pumpWidget(MaterialApp(
      home: Scaffold(
        body: Builder(
          builder: (c) => TextButton(
              onPressed: () => onTap(c), child: const Text('open')),
        ),
      ),
    ));
    await t.tap(find.text('open'));
    await t.pumpAndSettle();
  }

  /// Lets fonts load, then closes the page and lets its live updates hang up.
  Future<void> finish(WidgetTester t) async {
    await t.runAsync(GoogleFonts.pendingFonts);
    await t.pumpAndSettle();
    await t.pumpWidget(const SizedBox());
    await t.pump(const Duration(minutes: 1));
    await t.pump(const Duration(minutes: 1));
  }

  const thread = CommentThread(
      id: 't1', start: 0, end: 5, quote: 'A line', createdBy: bob, count: 2);
  Map<String, dynamic> comment(String id, String user, String? parent) => {
        'id': id,
        'parent_id': parent,
        'user_id': user,
        'body': 'body $id',
        'media_url': null,
        'media_type': null,
        'created_at': '2026-12-27T12:00:00Z',
        'comment_likes': [],
      };

  Future<void> openComments(WidgetTester t) => open(
        t,
        (c) => showCommentSheet(
          context: c,
          palette: _palette,
          bookId: 'b1',
          bookclubId: 'k1',
          thread: thread,
        ),
      );

  testWidgets('a comment can be reported with a reason', (t) async {
    backend.answers['comments'] = [
      comment('c1', bob, null),
      comment('c2', myId, 'c1'),
    ];
    backend.answers['get_profiles_basic'] = [
      {'id': bob, 'username': 'bob', 'avatar_url': null}
    ];
    await openComments(t);

    // only on other people's comments
    expect(find.byTooltip('Report or block'), findsOneWidget);
    await t.tap(find.byTooltip('Report or block'));
    await t.pumpAndSettle();
    await t.tap(find.text('Report comment'));
    await t.pumpAndSettle();

    await t.tap(find.text('Send report'));
    await t.pumpAndSettle();
    expect(find.text('Pick a reason first.'), findsOneWidget);
    expect(backend.bodies('POST', 'report_content'), isEmpty);

    await t.tap(find.text('Hate speech'));
    await t.tap(find.text('Send report'));
    await t.pumpAndSettle();
    expect(backend.bodies('POST', 'report_content').single, {
      'p_kind': 'comment',
      'p_id': 'c1',
      'p_reason': 'Hate speech',
      'p_details': '',
    });
    await finish(t);
  });

  testWidgets('blocking reloads, and replies to hidden comments stay',
      (t) async {
    backend.answers['comments'] = [
      comment('c1', bob, null),
      comment('c2', myId, 'c1'),
    ];
    await openComments(t);
    await t.tap(find.byTooltip('Report or block'));
    await t.pumpAndSettle();
    await t.tap(find.textContaining('Block '));
    await t.pumpAndSettle();
    backend.answers['comments'] = [comment('c2', myId, 'c1')]; // server hides c1
    await t.tap(find.text('Block'));
    await t.pumpAndSettle();

    expect(backend.bodies('POST', 'block_user').single, {'p_user': bob});
    expect(find.text('body c1'), findsNothing);
    expect(find.text('body c2'), findsOneWidget);
    await finish(t);
  });

  testWidgets('a blocked profile is hidden until unblocked', (t) async {
    backend.answers['get_public_profile'] = [
      {'username': 'bob', 'bio': 'hello', 'created_at': '2026-01-01T00:00:00Z'}
    ];
    SafetyService.blockedIds.value = {bob};
    t.view.physicalSize = const Size(1080, 2200);
    t.view.devicePixelRatio = 3;
    addTearDown(t.view.reset);
    await t.pumpWidget(const MaterialApp(home: PublicProfilePage(userId: bob)));
    await t.pumpAndSettle();
    expect(find.text('hello'), findsNothing);
    await t.tap(find.text('Unblock'));
    await t.pumpAndSettle();
    expect(find.text('hello'), findsOneWidget);
    expect(find.byTooltip('Report or block'), findsOneWidget);
    await finish(t);
  });

  testWidgets('the blocked list unblocks', (t) async {
    backend.answers['my_blocked_people'] = [
      {'id': bob, 'username': 'bob', 'avatar_url': null}
    ];
    await t.pumpWidget(const MaterialApp(home: BlockedPeoplePage()));
    await t.pumpAndSettle();
    expect(find.text('@bob'), findsOneWidget);
    await t.tap(find.text('Unblock'));
    await t.pumpAndSettle();
    expect(find.text('You haven\'t blocked anyone.'), findsOneWidget);
    expect(SafetyService.blockedIds.value, isEmpty);
    await finish(t);
  });

  testWidgets('the rules must be agreed to, and both tabs open', (t) async {
    bool? agreed;
    await open(t, (c) async {
      agreed = await showPrivacyPolicySheet(c, mustAgree: true);
    });
    expect(find.byIcon(Icons.close_rounded), findsNothing);
    await t.tapAt(const Offset(180, 10)); // outside
    await t.pumpAndSettle();
    expect(find.text('What is not allowed'), findsOneWidget);
    await t.tap(find.text('Privacy Policy'));
    await t.pumpAndSettle();
    expect(find.text('1. What we collect'), findsOneWidget);
    await t.tap(find.text('I agree'));
    await t.pumpAndSettle();
    expect(agreed, isTrue);
    await finish(t);
  });

  test('a report is also emailed', () async {
    await SafetyService.report(
        kind: ReportKind.user, id: bob, reason: 'Spam or scam');
    await Future.delayed(const Duration(milliseconds: 500));
    final mail = backend.bodies('POST', 'send-support-email').single as Map;
    expect(mail['subject'], 'Report: user, Spam or scam');
    expect(mail['message'], contains(bob));
  });

  test('accounts from before the rules have not agreed', () {
    expect(SafetyService.hasAcceptedTerms, isFalse);
  });
}
