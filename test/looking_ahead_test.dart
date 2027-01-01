import 'package:deer_bookclub_app/screens/epub/reader/widgets/looking_card.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support/club_page.dart';
import 'support/reader.dart';

/// The book opens at 40% of 48 pages and is turned to page 21 (44%).
Iterable<double> _saved() => api
    .bodies('POST', 'bookclub_book_progress')
    .map((b) => ((b as Map)['progress'] as num).toDouble());

/// Drags the slider, in steps, to [page]. Long enough for progress to save.
Future<void> _slideTo(WidgetTester t, int page) async {
  if (find.byType(Slider).hitTestable().evaluate().isEmpty) {
    await t.tapAt(const Offset(195, 300)); // shows the bars
    await settle(t, times: 10);
  }
  final box = t.getRect(find.byType(Slider));
  final slider = t.widget<Slider>(find.byType(Slider));
  double x(num p) => box.left + 24 + (box.width - 48) * p / slider.max;
  final finger = await t.startGesture(Offset(x(readerPage(t)), box.center.dy));
  final from = readerPage(t);
  for (var i = 1; i <= 12; i++) {
    await finger.moveTo(
      Offset(x(from + (page - from) * i / 12), box.center.dy),
    );
    await t.pump();
  }
  await finger.up();
  await settle(t, times: 10);
  await t.pump(const Duration(seconds: 3));
  await settle(t, times: 10);
  expect(readerPage(t), page);
}

Future<void> _turn(WidgetTester t, {bool back = false}) async {
  await t.tapAt(Offset(back ? 20 : 370, 300));
  await t.pump(); // the turn starts
  await t.pump(const Duration(milliseconds: 400));
  await t.pump(const Duration(seconds: 3));
  await settle(t, times: 10);
}

final _card = find.byType(LookingCard);

void main() {
  loadReaderFonts();

  for (final dark in [true, false]) {
    readerTest(
      'a peek at the last page is not finishing (dark: $dark)',
      dark: dark,
      (t) async {
        final before = _saved().toList();
        expect(before.every((p) => p < 0.5), isTrue);
        await _slideTo(t, 47);

        expect(
          find.text('Just looking? Your place is still page 21.'),
          findsOneWidget,
        );
        expect(find.text('This doesn’t count as finished.'), findsOneWidget);
        await shot(t, 'looking-${dark ? 'dark' : 'light'}');
        expect(_saved(), before);

        await t.tap(find.text('Back to page 21'));
        await settle(t, times: 10);
        expect(readerPage(t), 20);
        expect(_card, findsNothing);
        await _turn(t); // and reading goes on as before
        expect(_card, findsNothing);
        expect(_saved().last, inInclusiveRange(0.44, 0.5));
      },
    );
  }

  readerTest('"I’ve read up to here" finishes it', (t) async {
    await _slideTo(t, 47);
    await t.tap(find.text('I’ve read up to here'));
    await t.pump(const Duration(seconds: 3));
    await settle(t, times: 10);
    expect(_card, findsNothing);
    expect(_saved().last, 1);
  });

  readerTest('turning pages after a jump is still looking', (t) async {
    final before = _saved().toList();
    await _slideTo(t, 45);
    expect(find.text('This doesn’t count as read.'), findsOneWidget);
    await _turn(t);
    expect(_card, findsNothing); // out of the way of the text
    await shot(t, 'looking-pill');
    await t.tap(find.text('Just looking. Your place: page 21'));
    await t.pump();
    expect(_card, findsOneWidget);
    await _turn(t);
    expect(readerPage(t), 47);
    expect(find.text('This doesn’t count as finished.'), findsOneWidget);
    expect(_saved(), before);
  });

  readerTest('reading to the last page finishes the book', (t) async {
    await _slideTo(t, 45);
    await t.tap(find.text('I’ve read up to here'));
    await settle(t, times: 10);
    await _turn(t);
    expect(_saved().last, lessThan(1));
    await _turn(t);
    expect(readerPage(t), 47);
    expect(_card, findsNothing);
    expect(_saved().last, 1);
  });

  readerTest('going back, and sliding past the end and back, ask nothing', (
    t,
  ) async {
    final before = _saved().toList();
    await _slideTo(t, 10);
    expect(_card, findsNothing);
    await _slideTo(t, 20); // still not past what was read
    expect(_card, findsNothing);
    await _slideTo(t, 47);
    await _slideTo(t, 12);
    expect(_card, findsNothing);
    expect(_saved(), before);
  });

  readerTest(
    'fits a small phone with large letters',
    size: const Size(320, 568),
    (t) async {
      t.platformDispatcher.textScaleFactorTestValue = 1.6;
      addTearDown(t.platformDispatcher.clearTextScaleFactorTestValue);
      await t.tapAt(const Offset(160, 300));
      await settle(t, times: 10);
      t.widget<Slider>(find.byType(Slider))
        ..onChangeStart!(20)
        ..onChanged!(60)
        ..onChangeEnd!(60);
      await settle(t, times: 10);
      expect(_card, findsOneWidget);
      expect(t.takeException(), isNull);
      await shot(t, 'looking-small');
    },
  );
}
