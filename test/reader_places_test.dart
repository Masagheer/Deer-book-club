import 'package:deer_bookclub_app/screens/epub/reader/comments/page_comments.dart';
import 'package:deer_bookclub_app/screens/epub/reader/comments/reply_notice.dart';
import 'package:deer_bookclub_app/screens/epub/reader/places/places_strip.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;

import 'support/club_page.dart';
import 'support/fake_backend.dart';
import 'support/reader.dart';

Map<String, dynamic> _member(
  String id,
  String name,
  double progress, {
  bool finished = false,
  bool show = true,
}) => {
  'user_id': id,
  'username': name,
  'avatar_url': 'pfp${name.length % 6 + 1}',
  'progress': progress,
  'finished': finished,
  'show_place': show,
};

List<Map<String, dynamic>> _club({bool show = true}) => [
  _member(myId, 'reader', 0.4, show: show),
  _member(hana, 'Hana', 0.2),
  _member('l', 'Layla', 0.45),
  _member('s', 'Sami', 0.452),
  _member('y', 'Yusuf', 0.86),
  _member('n', 'Noor', 0),
];

Future<void> _bars(WidgetTester t) async {
  await t.tapAt(const Offset(160, 300));
  await settle(t, times: 10);
}

Future<void> _settings(WidgetTester t) async {
  await _bars(t);
  await t.tap(find.byIcon(Icons.text_fields_rounded).hitTestable());
  await settle(t, times: 10);
  await t.tap(find.text('Club'));
  await settle(t, times: 5);
}

void main() {
  loadReaderFonts();

  test('people on nearly the same page don\'t cover each other', () {
    expect(PlacesStrip.spread([10, 11, 200], 300), [10, 24, 200]);
    expect(PlacesStrip.spread([299, 300], 300), [286, 300]);
    final many = PlacesStrip.spread(List.filled(40, 300.0), 300);
    expect(many.first, greaterThanOrEqualTo(0));
    expect(many.last, 300);
  });

  for (final dark in [true, false]) {
    readerTest(
      'friends over the slider, and the list (dark: $dark)',
      dark: dark,
      before: () => api.answers['club_places'] = _club(),
      (t) async {
        await _bars(t);
        final strip = t.widget<PlacesStrip>(find.byType(PlacesStrip));
        // not me, and not Noor, who hasn't started
        expect(
          {for (final f in strip.friends) f.who.name},
          {'Hana', 'Layla', 'Sami', 'Yusuf'},
        );
        // a picture sits over its page: Yusuf's is at 86% of the line
        final box = t.getRect(find.byType(PlacesStrip));
        final last = t.getCenter(find.byType(PlaceFace).last).dx;
        expect((last - box.left - 24) / (box.width - 48), closeTo(0.86, 0.03));
        await shot(t, 'places-bar-${dark ? 'dark' : 'light'}');

        await t.tap(find.byType(PlacesStrip));
        await settle(t, times: 20);
        expect(find.text('Where everyone is'), findsOneWidget);
        double y(String name) => t.getTopLeft(find.text(name)).dy;
        expect([
          y('Yusuf'),
          y('Sami'),
          y('Layla'),
          y('You'),
          y('Hana'),
          y('Noor'),
        ], isSorted);
        expect(find.text('86%'), findsOneWidget);
        // Sami, Layla, and me as I am now: it was 40% when it loaded
        expect(find.text('45%'), findsNWidgets(3));
        expect(find.text('Hasn’t started yet'), findsOneWidget);
        await shot(t, 'places-sheet-${dark ? 'dark' : 'light'}');
      },
    );
  }

  readerTest(
    'who is in which chapter',
    before: () => api.answers['club_places'] = _club(),
    (t) async {
      await _bars(t);
      (t.state(find.byType(Scaffold).first) as ScaffoldState).openEndDrawer();
      await settle(t, times: 15);
      expect(
        find.textContaining('you’re here with Layla and 1 more'),
        findsOneWidget,
      );
      expect(find.text('Yusuf is further on, in Part 6'), findsOneWidget);
      await shot(t, 'places-chapters');
      await t.tap(find.text('Yusuf is further on, in Part 6'));
      await settle(t, times: 20);
      expect(find.text('Where everyone is'), findsOneWidget);
    },
  );

  readerTest(
    'reading alone, or offline, the bar is as before',
    before: () =>
        api.answers['club_places'] = http.Response('{"message":"x"}', 500),
    (t) async {
      await _bars(t);
      expect(find.byType(PlacesStrip), findsNothing);
      expect(find.text('21 / 48'), findsOneWidget);
      await t.tap(find.byIcon(Icons.text_fields_rounded).hitTestable());
      await settle(t, times: 10);
      await t.tap(find.text('Club'));
      await settle(t, times: 5);
      expect(find.text('Show friends where I am'), findsNothing);
      expect(find.text('Just a hint'), findsOneWidget);
    },
  );

  readerTest(
    'show, a hint, or hide comments',
    before: () {
      api.answers['club_places'] = _club();
    },
    (t) async {
      // my comment at 5% is on page 3
      t.widget<PageView>(find.byType(PageView)).controller!.jumpToPage(2);
      await settle(t, times: 10);
      final bubble = find.text('9+');
      expect(bubble, findsOneWidget);
      expect(find.byType(CommentHint), findsNothing);

      await _settings(t);
      await shot(t, 'comment-settings');
      await t.tap(find.text('Just a hint'));
      await settle(t, times: 10);
      await t.tapAt(const Offset(195, 700)); // closes the settings
      await t.pump(const Duration(seconds: 6));
      await settle(t, times: 10);
      expect(bubble, findsNothing);
      expect(find.text('12 comments here'), findsOneWidget);
      await shot(t, 'comment-hint');
      await t.tap(find.text('12 comments here'));
      await settle(t);
      expect(find.text('comment number 0'), findsOneWidget);
      await t.tap(find.byIcon(Icons.close));
      await settle(t);

      await _settings(t);
      await t.tap(find.text('Hide them'));
      await settle(t, times: 10);
      await t.tapAt(const Offset(195, 700));
      await settle(t, times: 10);
      expect(bubble, findsNothing);
      expect(find.byType(CommentHint), findsNothing);
      // friends go too: above the slider and in the chapter list
      expect(find.byType(Slider), findsOneWidget);
      expect(find.byType(PlaceFace), findsNothing);
      final page = t.state<ScaffoldState>(find.byType(Scaffold).first);
      page.openEndDrawer();
      await settle(t, times: 15);
      expect(find.text('Part 6'), findsOneWidget);
      expect(find.byType(PlaceFace), findsNothing);
      expect(find.textContaining('further on'), findsNothing);
      page.closeEndDrawer();
      await settle(t, times: 15);
      await replyArrives(t);
      expect(find.byType(ReplyNotice), findsNothing);
    },
  );

  readerTest(
    '"Show friends where I am" is saved, or says it is not',
    before: () => api.answers['club_places'] = _club(show: false),
    (t) async {
      await _settings(t);
      Switch toggle() => t.widget<Switch>(find.byType(Switch));
      expect(toggle().value, isFalse);
      await t.tap(find.byType(Switch));
      await settle(t, times: 10);
      expect(toggle().value, isTrue);
      expect(api.bodies('POST', 'set_show_place'), [
        {'p_club': clubId, 'p_on': true},
      ]);

      api.answers['set_show_place'] = http.Response('{"message":"x"}', 500);
      await t.tap(find.byType(Switch));
      await settle(t, times: 10);
      expect(toggle().value, isTrue);
      expect(
        find.text('Could not save. Check your connection.'),
        findsOneWidget,
      );
    },
  );

  readerTest(
    'fits a small phone with large letters',
    size: const Size(320, 568),
    before: () => api.answers['club_places'] = _club(),
    (t) async {
      t.platformDispatcher.textScaleFactorTestValue = 1.6;
      addTearDown(t.platformDispatcher.clearTextScaleFactorTestValue);
      await _settings(t);
      expect(t.takeException(), isNull);
      await t.tapAt(const Offset(2, 560));
      await settle(t, times: 10);
      await t.tap(find.byType(PlacesStrip));
      await settle(t, times: 20);
      expect(t.takeException(), isNull);
      await shot(t, 'places-small');
    },
  );
}

final isSorted = predicate<List<double>>((l) {
  for (var i = 1; i < l.length; i++) {
    if (l[i] <= l[i - 1]) return false;
  }
  return true;
}, 'from top to bottom');
