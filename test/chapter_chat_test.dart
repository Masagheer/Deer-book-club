import 'package:deer_bookclub_app/screens/epub/reader/chat/book_sections.dart';
import 'package:deer_bookclub_app/screens/epub/reader/chat/chapter_end.dart';
import 'package:deer_bookclub_app/screens/epub/reader/chat/chat_button.dart';
import 'package:deer_bookclub_app/screens/epub/reader/models/reader_models.dart';
import 'package:deer_bookclub_app/screens/epub/reader/widgets/drop_notice.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'support/club_page.dart';
import 'support/epub_file.dart';
import 'support/fake_backend.dart';
import 'support/reader.dart';

const sami = 's';
const noor = 'n';
const _quote = 'Do you think amethysts can be the souls of good violets?';

// the parts of the test book, as [start, end)
final _parts = () {
  var at = 0;
  return [
    for (final c in prose())
      (start: at, end: at += c.fold(0, (a, p) => a + p.length + 1)),
  ];
}();
final _total = _parts.last.end;

/// Hana and Sami finished [part] and talked; Noor is almost there.
void _club(int part, {bool talk = true}) {
  final p = _parts[part];
  final threads = [
    if (talk) ...[
      {
        'id': 'talk',
        'start_char': p.end - 1,
        'end_char': p.end - 1,
        'quote': '',
        'created_by': hana,
        'n': 2,
      },
      {
        'id': 'during',
        'start_char': p.start + 900,
        'end_char': p.start + 950,
        'quote': _quote,
        'created_by': hana,
        'n': 1,
      },
      // another chapter's has no place in this one
      {
        'id': 'other',
        'start_char': _parts[part - 1].end - 1,
        'end_char': _parts[part - 1].end - 1,
        'quote': '',
        'created_by': hana,
        'n': 1,
      },
    ],
  ];
  final comments = <Map<String, dynamic>>[];
  void say(String thread, String user, String body, String at) => comments.add({
    'id': 'c${comments.length}',
    'thread_id': thread,
    'parent_id': null,
    'user_id': user,
    'body': body,
    'media_url': null,
    'media_type': null,
    'created_at': at,
    'comment_likes': [],
  });
  if (talk) {
    say('talk', hana, 'Ok but the brooch', '2026-12-31T10:00:00Z');
    say('talk', sami, 'Who talks like that', '2026-12-31T12:00:00Z');
    say('during', hana, 'I read this twice', '2026-12-30T10:00:00Z');
    say('other', hana, 'the last one', '2026-12-29T10:00:00Z');
  }
  final joins = [
    if (talk) ...[
      {
        'at_char': p.end - 1,
        'user_id': hana,
        'joined_at': '2026-12-31T09:00:00Z',
      },
      {
        'at_char': p.end - 1,
        'user_id': sami,
        'joined_at': '2026-12-31T11:00:00Z',
      },
    ],
  ];
  Map<String, dynamic> member(String id, String name, double at) => {
    'user_id': id,
    'username': name,
    'avatar_url': 'pfp3',
    'progress': at,
    'finished': false,
    'show_place': true,
  };
  api.answers
    ..['GET comment_threads'] = ((_) => [
      for (final t in threads)
        {
          ...t,
          'comments': [
            {'count': comments.where((c) => c['thread_id'] == t['id']).length},
          ],
        },
    ])
    ..['POST comment_threads'] = ((body) {
      final row = {...body as Map<String, dynamic>, 'id': 'new'};
      threads.add(row.cast());
      return row;
    })
    ..['POST comments'] = ((body) {
      say(body['thread_id'], myId, body['body'], '2027-01-01T10:00:00Z');
      return [];
    })
    ..['GET chapter_joins'] = ((_) => joins)
    ..['POST chapter_joins'] = ((body) {
      joins.add({
        'at_char': body['at_char'],
        'user_id': body['user_id'],
        'joined_at': '2026-12-31T20:00:00Z',
      });
      return [];
    })
    ..['get_profiles_basic'] = [
      {'id': hana, 'username': 'Hana', 'avatar_url': 'pfp3'},
      {'id': sami, 'username': 'Sami', 'avatar_url': 'pfp2'},
      {'id': noor, 'username': 'Noor', 'avatar_url': 'pfp5'},
      {'id': myId, 'username': 'reader', 'avatar_url': 'pfp1'},
    ]
    ..['club_places'] = [
      member(myId, 'reader', 0.4),
      member(hana, 'Hana', 0.95),
      member(noor, 'Noor', (p.start + (p.end - p.start) * 0.5) / _total),
    ];
  api.query['comments'] = (q) {
    final ids = q['thread_id'];
    if (ids == null) return null;
    return [
      for (final c in comments)
        if (ids.contains(c['thread_id'] as String)) c,
    ];
  };
}

/// Turns pages until the end of a chapter.
Future<void> _toEnd(WidgetTester t, Type what) async {
  for (var i = 0; i < 28; i++) {
    if (find.byType(what).evaluate().isNotEmpty) return;
    final c = t.widget<PageView>(find.byType(PageView)).controller!;
    if (readerPage(t) >= 47) break;
    c.jumpToPage(readerPage(t) + 1);
    await settle(t, times: 4);
  }
  fail('no $what');
}

Future<void> _arrives(WidgetTester t, String user, int at) async {
  final channel = Supabase.instance.client
      .getChannels()
      // ignore: invalid_use_of_internal_member
      .firstWhere((c) => c.topic.contains('chapter-joins'));
  channel.trigger('insert', {
    'data': {
      'schema': 'public',
      'table': 'chapter_joins',
      'commit_timestamp': '2027-01-01T12:00:00Z',
      'type': 'INSERT',
      'errors': null,
      'columns': [
        {'name': 'at_char', 'type': 'int4'},
        {'name': 'user_id', 'type': 'text'},
        {'name': 'joined_at', 'type': 'text'},
      ],
      'record': {
        'at_char': at,
        'user_id': user,
        'joined_at': '2027-01-01T11:00:00Z',
      },
    },
  });
  await settle(t, times: 10);
}

void main() {
  loadReaderFonts();

  group('chapters', () {
    String name(String title) =>
        BookSection(start: 0, end: 1, title: title, last: false).name;

    test('are called by their number, or by their title', () {
      expect(name('Chapter 13'), 'chapter 13');
      expect(name('CHAPTER XIII. The Delights'), 'chapter XIII');
      expect(name('Chapter Twenty-One: Home'), 'chapter twenty-one');
      expect(name('13. The Delights of Anticipation'), 'chapter 13');
      expect(name('7'), 'chapter 7');
      expect(name('IV. The Road'), 'chapter IV');
      expect(name('Prologue'), 'Prologue');
      expect(name('I Am Born'), 'I Am Born');
      expect(name('1984 and after'), '1984 and after');
      expect(name('Chapters of my life'), 'Chapters of my life');
    });

    test('follow the contents, without covers and split files', () {
      ReaderChapter file(int length) =>
          ReaderChapter('', [ReaderBlock('x' * (length - 1))]);
      TocNode node(String title, int at, [List<TocNode> in_ = const []]) =>
          TocNode(title, null, null, [...in_])..charOffset = at;
      final sections = BookSection.of(
        [file(50), file(2000), file(3000), file(4000), file(5000), file(2000)],
        [
          node('Cover', 0),
          node('Part One', 50, [
            node('1. Home', 50), // in two files
            node('2. Away', 5050, [node('A scene in it', 6000)]),
          ]),
          node('3. Back', 9050),
          node('Acknowledgements', 14050),
        ],
      );
      expect(
        [for (final s in sections) (s.title, s.start, s.end)],
        [
          ('1. Home', 50, 5050),
          ('2. Away', 5050, 9050),
          ('3. Back', 9050, 14050),
        ],
      );
    });
  });

  // the first chapter that ends after page 21 with room under it
  const part = int.fromEnvironment('PART', defaultValue: 3);

  for (final dark in [true, false]) {
    readerTest(
      'the end of a chapter, and its chat (dark: $dark)',
      dark: dark,
      before: () => _club(part),
      (t) async {
        await _toEnd(t, ChapterEnd);
        expect(find.text('You finished Part $part'), findsOneWidget);
        await shot(t, 'chapter-end-${dark ? 'dark' : 'light'}');
        final page = readerPage(t);

        await t.tap(find.text('Join the chapter chat'));
        await settle(t, times: 25);
        expect(find.text('Part $part chat'), findsOneWidget);
        expect(find.text('Part $part finished'), findsOneWidget);
        expect(api.bodies('POST', 'chapter_joins').single, {
          'book_id': bookId,
          'at_char': _parts[part].end - 1,
          'user_id': myId,
        });
        double y(String text) => t.getTopLeft(find.text(text)).dy;
        final order = [
          y('Hana finished the chapter and joined'),
          y('Ok but the brooch'),
          y('Sami finished the chapter and joined'),
          y('Who talks like that'),
          y('You joined'),
        ];
        expect(order, [...order]..sort());
        // during the chapter is above, and only when asked for
        expect(find.text('I read this twice'), findsNothing);
        await shot(t, 'chapter-chat-${dark ? 'dark' : 'light'}');
        await t.tap(find.text('Everything said in this chapter'));
        await settle(t, times: 20);
        expect(find.text('I read this twice'), findsOneWidget);
        expect(find.text(_quote), findsOneWidget);
        expect(find.text('the last one'), findsNothing);
        expect(find.text('Everything said in this chapter'), findsNothing);
        await shot(t, 'chapter-chat-up-${dark ? 'dark' : 'light'}');

        await t.enterText(find.byType(TextField), 'Anne does');
        await t.tap(find.byIcon(Icons.send_rounded));
        await settle(t, times: 25);
        expect(api.bodies('POST', 'comments').single['thread_id'], 'talk');
        expect(find.text('Anne does'), findsOneWidget);

        await t.tap(find.byTooltip('Close'));
        await settle(t, times: 20);
        expect(readerPage(t), page);
        expect(find.text('Open the chapter chat'), findsOneWidget);
      },
    );
  }

  readerTest('pulling down shows the rest too', before: () => _club(part), (
    t,
  ) async {
    await _toEnd(t, ChapterEnd);
    await t.tap(find.text('Join the chapter chat'));
    await settle(t, times: 25);
    await t.drag(find.byType(ListView).last, const Offset(0, 200));
    await settle(t, times: 20);
    expect(find.text('I read this twice'), findsOneWidget);
  });

  readerTest('the first to finish', before: () => _club(part, talk: false), (
    t,
  ) async {
    await _toEnd(t, ChapterEnd);
    expect(
      find.textContaining(
        RegExp(r'^Be the first to talk about it\. Noor has \d pages to go\.$'),
      ),
      findsOneWidget,
    );
    await t.tap(find.text('Join the chapter chat'));
    await settle(t, times: 25);
    await t.enterText(find.byType(TextField), 'hello?');
    await t.tap(find.byIcon(Icons.send_rounded));
    await settle(t, times: 25);
    final made = api.bodies('POST', 'comment_threads').single;
    expect(made['quote'], '');
    expect(made['start_char'], _parts[part].end - 1);
    expect(made['end_char'], made['start_char']);
    expect(find.text('hello?'), findsOneWidget);
    expect(find.text('Part $part finished'), findsOneWidget);
  });

  readerTest(
    'a friend arrives while I am in the chat',
    before: () => _club(part),
    (t) async {
      await _toEnd(t, ChapterEnd);
      await _arrives(t, sami, _parts[part].end - 1);
      expect(find.byType(DropNotice), findsNothing); // only inside the chat
      await t.tap(find.text('Join the chapter chat'));
      await settle(t, times: 25);
      await _arrives(t, noor, _parts[part + 1].end - 1);
      expect(find.byType(DropNotice), findsNothing); // in another chapter
      await _arrives(t, noor, _parts[part].end - 1);
      expect(find.text('Noor finished Part $part'), findsOneWidget);
      expect(find.text('Noor finished the chapter and joined'), findsOneWidget);
      await shot(t, 'chapter-arrival');
      await t.pump(const Duration(seconds: 9));
      await settle(t, times: 20);
      expect(find.byType(DropNotice), findsNothing);
    },
  );

  readerTest('"Next chapter" turns the page', before: () => _club(part), (
    t,
  ) async {
    await _toEnd(t, ChapterEnd);
    final page = readerPage(t);
    await t.tap(find.text('Next chapter'));
    await settle(t, times: 20);
    expect(readerPage(t), page + 1);
    expect(find.byType(ChapterEnd), findsNothing);
  });

  readerTest(
    'the book\'s chat shows it after the chapter',
    before: () => _club(part),
    (t) async {
      await _toEnd(t, ChapterEnd);
      await t.tapAt(const Offset(160, 200));
      await settle(t, times: 10);
      await t.tap(find.byType(ChatButton));
      await settle(t, times: 20);
      expect(find.text('I read this twice'), findsOneWidget);
      expect(find.text('Ok but the brooch'), findsOneWidget);
      await t.tap(find.text('Part $part finished'));
      await settle(t, times: 25);
      expect(find.text('Part $part chat'), findsOneWidget);
    },
  );

  readerTest(
    'a full page has only the small button',
    before: () => _club(part),
    size: const Size(390, 700),
    (t) async {
      await _toEnd(t, ChapterPill);
      expect(find.byType(ChapterEnd), findsNothing);
      await shot(t, 'chapter-pill');
      await t.tap(find.byType(ChapterPill));
      await settle(t, times: 25);
      expect(find.text('Everyone here has finished it'), findsOneWidget);
    },
  );

  readerTest(
    'without the update the chat still opens',
    before: () {
      _club(part);
      api.answers['GET chapter_joins'] = http.Response('{"message":"x"}', 404);
      api.answers['POST chapter_joins'] = http.Response('{"message":"x"}', 404);
    },
    (t) async {
      await _toEnd(t, ChapterEnd);
      expect(
        find.textContaining('Your club is talking about it.'),
        findsOneWidget,
      );
      await t.tap(find.text('Join the chapter chat'));
      await settle(t, times: 25);
      expect(find.text('Ok but the brooch'), findsOneWidget);
    },
  );

  readerTest(
    '"Hide them" hides the card',
    before: () {
      _club(part);
      SharedPreferences.setMockInitialValues({'reader_comments': 2});
    },
    (t) async {
      for (var i = readerPage(t); i < 32; i++) {
        t.widget<PageView>(find.byType(PageView)).controller!.jumpToPage(i);
        await settle(t, times: 3);
        expect(find.byType(ChapterEnd), findsNothing);
        expect(find.byType(ChapterPill), findsNothing);
      }
    },
  );

  readerTest(
    'whoever hides their place is not announced',
    before: () {
      _club(part);
      (api.answers['club_places'] as List)[0]['show_place'] = false;
    },
    (t) async {
      await _toEnd(t, ChapterEnd);
      await t.tap(find.text('Join the chapter chat'));
      await settle(t, times: 25);
      expect(find.text('Ok but the brooch'), findsOneWidget);
      expect(api.bodies('POST', 'chapter_joins'), isEmpty);
    },
  );

  readerTest(
    'fits a small phone with large letters',
    size: const Size(320, 568),
    before: () => _club(part),
    (t) async {
      t.platformDispatcher.textScaleFactorTestValue = 1.6;
      addTearDown(t.platformDispatcher.clearTextScaleFactorTestValue);
      await settle(t, times: 20);
      for (var i = 0; i < 40; i++) {
        if (find.byType(ChapterEnd).evaluate().isNotEmpty) break;
        if (find.byType(ChapterPill).evaluate().isNotEmpty) break;
        final c = t.widget<PageView>(find.byType(PageView)).controller!;
        c.jumpToPage(readerPage(t) + 1);
        await settle(t, times: 4);
      }
      expect(t.takeException(), isNull);
      await shot(t, 'chapter-small');
    },
  );
}
