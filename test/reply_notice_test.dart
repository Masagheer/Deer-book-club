import 'package:deer_bookclub_app/screens/epub/reader/comments/reply_notice.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'support/club_page.dart';
import 'support/reader.dart';

/// What the live updates send when a notification is written.
Future<void> _arrives(
  WidgetTester t, {
  String id = 'n1',
  String type = 'book_reply',
  String thread = 't1',
  String book = bookId,
  String text = 'I was holding my breath too',
}) async {
  final channel = Supabase.instance.client
      .getChannels()
      // ignore: invalid_use_of_internal_member
      .firstWhere((c) => c.topic.contains('book-replies'));
  channel.trigger('insert', {
    'data': {
      'schema': 'public',
      'table': 'notifications',
      'commit_timestamp': '2027-01-01T12:00:00Z',
      'type': 'INSERT',
      'errors': null,
      'columns': [
        for (final c in [
          'id',
          'type',
          'thread_id',
          'book_id',
          'comment_id',
          'sender_id',
          'comment_text',
        ])
          {'name': c, 'type': 'text'},
      ],
      'record': {
        'id': id,
        'type': type,
        'thread_id': thread,
        'book_id': book,
        'comment_id': 'c12',
        'sender_id': hana,
        'comment_text': text,
      },
    },
  });
  await settle(t, times: 10);
}

void main() {
  loadReaderFonts();

  for (final dark in [true, false]) {
    readerTest('View reply opens it over my page (dark: $dark)', dark: dark, (
      t,
    ) async {
      await _arrives(t);
      expect(find.text('Hana replied to you'), findsOneWidget);
      final where = t.widget<Text>(find.textContaining('holding my breath'));
      expect(
        where.data,
        matches(RegExp(r'^Page \d+: “I was holding my breath too”$')),
      );
      await shot(t, 'notice-${dark ? 'dark' : 'light'}');

      final page = where.data!.split(':').first;
      await t.tap(find.text('View reply'));
      await settle(t);

      expect(find.byType(ReplyNotice), findsNothing);
      expect(find.text('$page. Your book stays on page 21'), findsOneWidget);
      expect(readerPage(t), 20);
      // the new reply is far down the list, and still on screen
      expect(find.text('comment number 12').hitTestable(), findsOneWidget);
      expect(api.bodies('PATCH', 'notifications'), [
        {'is_read': true},
      ]);
      await shot(t, 'sheet-${dark ? 'dark' : 'light'}');

      await t.tap(find.byIcon(Icons.close));
      await settle(t);
      expect(readerPage(t), 20);
    });
  }

  readerTest('it stays 8 seconds, and waits while something covers it', (
    t,
  ) async {
    await _arrives(t);
    await t.pump(const Duration(seconds: 5));
    showDialog<void>(
      context: t.element(find.byType(PageView)),
      builder: (_) => const Text('settings'),
    );
    await settle(t, times: 10);
    await t.pump(const Duration(seconds: 30));
    Navigator.of(t.element(find.text('settings'))).pop();
    await settle(t, times: 10);
    expect(find.byType(ReplyNotice), findsOneWidget);
    await t.pump(const Duration(seconds: 3));
    await settle(t, times: 15);
    expect(find.byType(ReplyNotice), findsNothing);
    expect(api.bodies('PATCH', 'notifications'), isEmpty); // still new
  });

  readerTest('a swipe up removes it, and the next one follows', (t) async {
    await _arrives(t);
    await _arrives(t, id: 'n2', text: 'older');
    await _arrives(t, id: 'n3', text: 'Sent a sticker');
    expect(find.byType(ReplyNotice), findsOneWidget);
    await t.fling(find.byType(ReplyNotice), const Offset(0, -200), 1500);
    await settle(t, times: 20);
    // only the latest of a conversation, and no quotes around a sticker
    expect(
      find.textContaining(RegExp(r'^Page \d+: Sent a sticker$')),
      findsOneWidget,
    );
  });

  readerTest('says nothing about other things', (t) async {
    await _arrives(t, type: 'book_comment');
    await _arrives(t, book: 'another-book');
    await _arrives(t, thread: 't2'); // a part I haven't reached
    await _arrives(t, thread: 'gone');
    expect(find.byType(ReplyNotice), findsNothing);
  });

  readerTest('not while that conversation is open', (t) async {
    await _arrives(t);
    await t.tap(find.text('View reply'));
    await settle(t);
    await _arrives(t, id: 'n2');
    await t.tap(find.byIcon(Icons.close));
    await settle(t);
    expect(find.byType(ReplyNotice), findsNothing);
  });

  readerTest(
    'fits a small phone with large letters, below the top bar',
    size: const Size(320, 568),
    (t) async {
      t.platformDispatcher.textScaleFactorTestValue = 1.6;
      addTearDown(t.platformDispatcher.clearTextScaleFactorTestValue);
      await t.tapAt(const Offset(160, 300)); // shows the bars
      await settle(t, times: 10);
      await _arrives(t);
      expect(t.takeException(), isNull);
      expect(t.getTopLeft(find.byType(ReplyNotice)).dy, greaterThan(30 + 56));
      await shot(t, 'small');
    },
  );
}
