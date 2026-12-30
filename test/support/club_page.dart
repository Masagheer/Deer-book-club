import 'dart:io';

import 'package:deer_bookclub_app/screens/bookclub/bookclub_details_page.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'fake_backend.dart';

const clubId = '00000000-0000-0000-0000-0000000000c1';
const bookId = '00000000-0000-0000-0000-0000000000b1';
const layla = '00000000-0000-0000-0000-00000000000b';
const omar = '00000000-0000-0000-0000-00000000000c';

/// A bookclub with five members, a current book, past books (one dropped),
/// links and rules, seen by someone who is [role] in it (null = hasn't joined).
/// [picture] turns a file name into the link of a cover.
void fillClub(
  FakeBackend api, {
  String? role = 'owner',
  bool private = false,
  bool book = true,
  String Function(String name)? picture,
}) {
  String? pic(String name) => picture?.call(name);
  Map<String, dynamic> bookRow(
    String id,
    String title,
    String author,
    String cover,
  ) => {
    'id': id,
    'bookclub_id': clubId,
    'title': title,
    'author': author,
    'cover_url': pic(cover),
    'chapter_count': 24,
    'created_at': '2026-12-03T10:00:00Z',
    'completed_at': '2026-11-28T10:00:00Z',
    'source': 'added',
  };
  final reading = [
    if (book) bookRow(bookId, 'House of Hollow', 'Krystal Sutherland', 'bookcover4.png'),
  ];
  final finished = [
    bookRow('b2', 'One Dark Window', 'Rachel Gillig', 'bookcover.png'),
    bookRow('b3', 'You Like It Darker', 'Stephen King', 'bookcover2.png'),
    {
      ...bookRow('b4', 'Rat Queens', 'Kurtis J. Wiebe', 'bookcover3.png'),
      'status': 'dropped',
    },
    bookRow('b5', 'The Likeness', 'Tana French', 'bookcover5.png'),
  ];
  final everyone = [
    if (role != null) (id: myId, role: role, name: 'maram', done: .42),
    (id: layla, role: role == 'owner' ? 'admin' : 'owner', name: 'layla.reads', done: .81),
    (id: omar, role: 'member', name: 'omar', done: 1.0),
    (id: 'u4', role: 'member', name: 'noor_and_books', done: 0.0),
    (id: 'u5', role: 'member', name: 'yusuf', done: .12),
  ];

  api.answers.addAll({
    'GET bookclubs': [
      {
        'id': clubId,
        'name': 'Moonlit Readers',
        'bio': 'Slow reads and strong tea',
        'image_url': null,
        'owner_id': role == 'owner' ? myId : layla,
        'created_at': '2026-03-12T10:00:00Z',
        'rules_enabled': true,
        'rules': [
          'Be kind and respectful',
          'No spoilers without a warning',
          'Read to the agreed chapter before we meet',
        ],
        'is_private': private,
        'approval_required': true,
        'interests': ['fantasy', 'mystery', 'horror'],
        'language': 'en',
        'country': 'BH',
      },
    ],
    'get_bookclub_card': [
      {
        'owner_username': role == 'owner' ? 'maram' : 'layla.reads',
        'owner_avatar_url': 'pfp2',
        'member_count': everyone.length,
        'approval_required': true,
      },
    ],
    'bookclub_members': [
      if (role != null)
        for (final (i, m) in everyone.indexed)
          {
            'user_id': m.id,
            'role': m.role,
            'joined_at': '2026-0${i + 3}-12T10:00:00Z',
            'rules_seen': true,
            'social_seen': true,
          },
    ],
    'get_profiles_basic': [
      for (final (i, m) in everyone.indexed)
        {'id': m.id, 'username': m.name, 'avatar_url': 'pfp${i + 2}'},
    ],
    'bookclub_book_progress': [
      for (final m in everyone)
        if (m.done > 0)
          {
            'user_id': m.id,
            'progress': m.done,
            'finished_at': m.done == 1 ? '2026-12-20T10:00:00Z' : null,
            'dnf_at': m.name == 'yusuf' ? '2026-12-21T10:00:00Z' : null,
          },
    ],
    'bookclub_social_links': [
      {'id': 'l1', 'url': 'https://discord.gg/moonlit', 'label': '', 'position': 0},
      {'id': 'l2', 'url': 'https://instagram.com/moonlit', 'label': '', 'position': 1},
      {'id': 'l3', 'url': 'https://chat.whatsapp.com/x', 'label': 'Meet-ups', 'position': 2},
    ],
    'club_acorns': 128,
    'yearend_state': null,
  });
  // the same table answers for the current book and for the finished ones
  api.query['bookclub_books'] = (q) =>
      q['status'] == 'eq.reading' ? reading : finished;
}

/// Gives the app a folder on the "phone", removed after the test.
void usePhoneFolder() {
  final home = Directory.systemTemp.createTempSync('deer');
  addTearDown(() => home.deleteSync(recursive: true));
  TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
      .setMockMethodCallHandler(
        const MethodChannel('plugins.flutter.io/path_provider'),
        (_) async => home.path,
      );
}

/// Lets real work (files, the fake server) and animations move on.
Future<void> settle(WidgetTester t, {int times = 40}) async {
  for (var i = 0; i < times; i++) {
    await t.runAsync(() => Future.delayed(const Duration(milliseconds: 4)));
    await t.pump(const Duration(milliseconds: 40));
  }
}

/// A test on the bookclub's page. Closes the page at the end, with the live
/// updates it listens to.
void clubTest(String name, Future<void> Function(WidgetTester t) body) =>
    testWidgets(name, (t) async {
      await body(t);
      await t.pumpWidget(const SizedBox());
      await t.runAsync(Supabase.instance.client.removeAllChannels);
      await t.pump(const Duration(minutes: 1));
    });

Future<void> openClub(
  WidgetTester t, {
  Size size = const Size(390, 844),
  double ratio = 3,
}) async {
  t.view.physicalSize = size * ratio;
  t.view.devicePixelRatio = ratio;
  addTearDown(t.view.reset);
  await t.pumpWidget(
    const MaterialApp(
      debugShowCheckedModeBanner: false,
      home: BookclubDetailsPage(bookclubId: clubId),
    ),
  );
  await settle(t);
}
