import 'package:deer_bookclub_app/screens/epub/reader/chat/chat_button.dart';
import 'package:deer_bookclub_app/screens/epub/reader/chat/chat_seen.dart';
import 'package:deer_bookclub_app/screens/epub/reader/comments/comment_models.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

import 'support/club_page.dart';
import 'support/epub_file.dart';
import 'support/fake_backend.dart';
import 'support/reader.dart';

const _quote =
    'unbraided hair streaming behind her in a torrent of brightness.';
const _seenKey = 'chat_seen_$bookId';

late List<Map<String, dynamic>> _threads;
late List<Map<String, dynamic>> _comments;

void _say(String thread, String id, String user, String body, {String? to}) =>
    _comments.add({
      'id': id,
      'thread_id': thread,
      'parent_id': to,
      'user_id': user,
      'body': body,
      'media_url': null,
      'media_type': null,
      'created_at': DateTime.utc(
        2026,
        12,
        28,
        9,
        _comments.length,
      ).toIso8601String(),
      'comment_likes': [],
    });

/// A club that talked at 20%, 40% and 90% of the book; I'm at about 44%.
void _club({bool empty = false}) {
  final total = prose().expand((c) => c).fold(0, (a, p) => a + p.length + 1);
  Map<String, dynamic> thread(String id, double at, String quote) => {
    'id': id,
    'book_id': bookId,
    'start_char': (total * at).round(),
    'end_char': (total * at).round() + 60,
    'quote': quote,
    'created_by': hana,
  };
  _comments = [];
  _threads = empty
      ? []
      : [
          thread('ahead', 0.9, ''),
          thread('passage', 0.4, _quote),
          thread('early', 0.2, ''),
        ];
  if (!empty) {
    _say('early', 'e1', hana, 'This chapter is so summer');
    _say('early', 'e2', myId, 'I want to live in it', to: 'e1');
    _say('passage', 'p1', hana, 'She runs everywhere. I love her');
    _say('passage', 'p2', myId, 'Every single time', to: 'p1');
    for (var i = 0; i < 3; i++) {
      _say('ahead', 'a$i', hana, 'the ending!!');
    }
  }
  api.answers
    ..['GET comment_threads'] = (_) => [
      for (final t in _threads)
        {
          ...t,
          'comments': [
            {'count': _comments.where((c) => c['thread_id'] == t['id']).length},
          ],
        },
    ];
  api.answers
    ..['POST comment_threads'] = (body) {
      final row = {...body as Map<String, dynamic>, 'id': 'new'};
      _threads.add(row);
      return row;
    }
    ..['POST comments'] = (body) {
      _say(
        body['thread_id'],
        'n${_comments.length}',
        myId,
        body['body'],
        to: body['parent_id'],
      );
      return [];
    };
  // only what it asks for, newest first, as the server does
  api.query['comments'] = (q) {
    final ids = q['thread_id'];
    if (ids == null) return null;
    return [
      for (final c in _comments.reversed)
        if (ids.contains(c['thread_id'] as String)) c,
    ];
  };
}

Future<void> _bars(WidgetTester t) async {
  await t.tapAt(const Offset(160, 300));
  await settle(t, times: 10);
}

Future<void> _openChat(WidgetTester t) async {
  await _bars(t);
  await t.tap(find.byType(ChatButton));
  await settle(t, times: 20);
}

Future<void> _write(WidgetTester t, String text) async {
  await t.enterText(find.byType(TextField), text);
  await t.tap(find.byIcon(Icons.send_rounded));
  await settle(t, times: 25);
}

int _unread(WidgetTester t) =>
    t.widget<ChatButton>(find.byType(ChatButton)).unread;

void main() {
  loadReaderFonts();

  for (final dark in [true, false]) {
    readerTest(
      'the club\'s comments as one chat, up to my page (dark: $dark)',
      dark: dark,
      before: _club,
      (t) async {
        await _bars(t);
        await shot(t, 'chat-button-${dark ? 'dark' : 'light'}');
        await t.tap(find.byType(ChatButton));
        await settle(t, times: 20);
        double y(Finder f) => t.getTopLeft(f).dy;
        final inOrder = [
          find.textContaining(RegExp(r'^Page \d+$')).last,
          find.text('This chapter is so summer'),
          find.text('I want to live in it'),
          find.text(_quote),
          find.text('She runs everywhere. I love her'),
          find.text('Every single time'),
          find.text('spoilers'),
          find.text('3 messages ahead. They show when you get there.'),
        ].map(y).toList();
        expect(inOrder, [...inOrder]..sort());
        expect(find.textContaining(RegExp(r'^Page \d+$')), findsNWidgets(2));
        // what is ahead isn't only hidden, it was never asked for
        expect(find.text('the ending!!'), findsNothing);
        // almost the whole screen: 30 is the clock, 8 more the gap
        expect(y(find.text('Chat').last), lessThan(70));
        await shot(t, 'chat-${dark ? 'dark' : 'light'}');
      },
    );
  }

  readerTest(
    'a message goes under the last paragraph of my page, unmarked',
    before: _club,
    (t) async {
      final page = readerPage(t);
      await _openChat(t);
      await _write(t, 'I am so calm right now');
      expect(find.text('I am so calm right now'), findsOneWidget);
      final made = api.bodies('POST', 'comment_threads').single;
      expect(made['quote'], '');
      final sent = api.bodies('POST', 'comments').single;
      expect(sent['thread_id'], 'new');
      expect(sent['parent_id'], isNull);

      // the next one joins it
      await _write(t, 'ok maybe not');
      expect(api.bodies('POST', 'comment_threads'), hasLength(1));
      expect(api.bodies('POST', 'comments').last['thread_id'], 'new');

      await t.tap(find.byTooltip('Close'));
      await settle(t, times: 20);
      expect(readerPage(t), page);
      // no bubble on this page, and my own messages aren't new to me
      expect(find.text('2'), findsNothing);
      expect(_unread(t), 0);
    },
  );

  readerTest('answering an earlier page writes there', before: _club, (
    t,
  ) async {
    await _openChat(t);
    await t.tap(find.text('This chapter is so summer'));
    await settle(t, times: 15);
    expect(find.text('Report or block'), findsOneWidget);
    expect(find.text('Delete'), findsNothing);
    await t.tap(find.text('Reply'));
    await settle(t, times: 15);
    expect(
      find.textContaining(
        RegExp(r'^Writing under page \d+, so Hana can see it$'),
      ),
      findsOneWidget,
    );
    await shot(t, 'chat-answer');
    await _write(t, 'it really is');
    final sent = api.bodies('POST', 'comments').single;
    expect(sent['thread_id'], 'early');
    expect(sent['parent_id'], 'e1');
    expect(find.textContaining('Writing under'), findsNothing);
    expect(
      t.getTopLeft(find.text('it really is')).dy,
      lessThan(t.getTopLeft(find.text(_quote)).dy),
    );
  });

  readerTest(
    'the number is what I have not seen',
    before: () {
      _club();
      api.answers['club_places'] = [
        for (final (id, name, at) in [
          (myId, 'reader', 0.4),
          (hana, 'Hana', 0.7),
        ])
          {
            'user_id': id,
            'username': name,
            'avatar_url': 'pfp3',
            'progress': at,
            'finished': false,
            'show_place': true,
          },
      ];
      SharedPreferences.setMockInitialValues({_seenKey: '{"early":1}'});
    },
    (t) async {
      await _bars(t);
      expect(_unread(t), 3); // one early, two at the passage, none from ahead
      await shot(t, 'chat-number');
      await t.tap(find.byType(ChatButton));
      await settle(t, times: 20);
      _say('passage', 'p3', hana, 'and the hair');
      // the live update asks for the comments again
      t.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      await settle(t, times: 20);
      expect(find.text('and the hair'), findsOneWidget);
      await t.tap(find.byTooltip('Close'));
      await settle(t, times: 20);
      expect(_unread(t), 0);
    },
  );

  readerTest('the passage opens its comments', before: _club, (t) async {
    await _openChat(t);
    await t.tap(find.text(_quote));
    await settle(t, times: 20);
    expect(find.text('Comments'), findsOneWidget);
    expect(find.text('Every single time'), findsNWidgets(2));
  });

  readerTest('nobody has written', before: () => _club(empty: true), (t) async {
    await _openChat(t);
    expect(find.text('Nobody has written yet'), findsOneWidget);
    await shot(t, 'chat-empty');
    await _write(t, 'Is anyone else scared of Marilla');
    expect(find.text('Is anyone else scared of Marilla'), findsOneWidget);
    expect(find.text('Nobody has written yet'), findsNothing);
  });

  readerTest('a message that fails stays in the field', before: _club, (
    t,
  ) async {
    await _openChat(t);
    api.answers['POST comments'] = http.Response('{"message":"x"}', 500);
    await _write(t, 'hello');
    expect(find.text('Could not send. Check your connection.'), findsOneWidget);
    expect(
      t.widget<TextField>(find.byType(TextField)).controller!.text,
      'hello',
    );
  });

  readerTest(
    'a long chat loads as I scroll up',
    before: () {
      _club();
      for (var i = 0; i < 70; i++) {
        _say('passage', 'm$i', hana, 'message $i');
      }
    },
    (t) async {
      await _openChat(t);
      expect(find.text('message 69'), findsOneWidget);
      for (var i = 0; i < 12; i++) {
        await t.drag(find.byType(ListView).last, const Offset(0, 600));
        await settle(t, times: 6);
      }
      expect(find.text('This chapter is so summer'), findsOneWidget);
    },
  );

  readerTest(
    '"Hide them" hides the chat',
    before: () {
      _club();
      SharedPreferences.setMockInitialValues({'reader_comments': 2});
    },
    (t) async {
      await _bars(t);
      expect(find.byType(Slider), findsOneWidget);
      expect(find.byType(ChatButton), findsNothing);
    },
  );

  readerTest(
    'fits a small phone with large letters and the keyboard',
    size: const Size(320, 568),
    before: _club,
    (t) async {
      t.platformDispatcher.textScaleFactorTestValue = 1.6;
      addTearDown(t.platformDispatcher.clearTextScaleFactorTestValue);
      await _openChat(t);
      t.view.viewInsets = const FakeViewPadding(bottom: 500);
      addTearDown(t.view.resetViewInsets);
      await settle(t, times: 10);
      expect(t.takeException(), isNull);
      await shot(t, 'chat-small');
    },
  );

  test('a deleted message does not hide the next new one', () async {
    SharedPreferences.setMockInitialValues({'chat_seen_b': '{"t":3}'});
    CommentThread thread(int count) => CommentThread(
      id: 't',
      start: 0,
      end: 1,
      quote: '',
      createdBy: '',
      count: count,
    );
    final seen = ChatSeen('b');
    await seen.load([]);
    await seen.lower([thread(2)]);
    expect(seen.unread([thread(3)]), 1);
  });
}
