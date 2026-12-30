import 'dart:async';

import 'package:deer_bookclub_app/screens/Account/account_settings.dart';
import 'package:deer_bookclub_app/services/ad_gate.dart';
import 'package:deer_bookclub_app/services/ad_ids.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';

import 'support/fake_backend.dart';

class _Ad implements ReadyAd {
  int shown = 0, thrownAway = 0;
  final closed = Completer<void>();

  @override
  Future<void> show() {
    shown++;
    return closed.future;
  }

  @override
  void dispose() => thrownAway++;
}

class _Ads implements AdSource {
  bool consent = true, hasAd = true, choices = false, broken = false;
  int asked = 0, changed = 0;
  final ads = <_Ad>[];

  @override
  Future<bool> askConsent() async {
    asked++;
    if (broken) throw StateError('no plugin');
    return consent;
  }

  @override
  Future<ReadyAd?> load() async {
    if (!hasAd) return null;
    ads.add(_Ad());
    return ads.last;
  }

  @override
  Future<bool> canChangeConsent() async => choices;

  @override
  Future<void> changeConsent() async => changed++;
}

void main() {
  late _Ads ads;
  var now = DateTime(2026);

  setUp(() {
    ads = _Ads();
    AdGate.reset(ads);
    AdGate.clock = () => now;
  });
  tearDown(() => AdGate.reset(ads));

  void read(Duration d) => now = now.add(d);

  testWidgets('the ad shows once, and the reader waits for it', (t) async {
    AdGate.bookOpened();
    await t.pump();
    read(const Duration(minutes: 5));

    var left = false;
    unawaited(AdGate.show().then((_) => left = true));
    AdGate.bookClosed(); // the page closing must not take the ad off screen
    await t.pump();
    expect(ads.ads.single.shown, 1);
    expect(ads.ads.single.thrownAway, 0);
    expect(left, isFalse);

    ads.ads.single.closed.complete();
    await t.pump();
    expect(left, isTrue);
    expect(ads.ads.single.thrownAway, 1);

    await AdGate.show(); // nothing left: returns
    expect(ads.ads.single.shown, 1);
  });

  testWidgets('a short look at a book shows no ad', (t) async {
    AdGate.bookOpened();
    await t.pump();
    read(const Duration(seconds: 10));
    await AdGate.show();
    expect(ads.ads.single.shown, 0);
    expect(ads.ads.single.thrownAway, 1);
  });

  testWidgets('no ad, no consent or no ads package never holds anyone up',
      (t) async {
    for (final break_ in [
      () => ads.hasAd = false,
      () => ads.consent = false,
      () => ads.broken = true,
    ]) {
      AdGate.reset(ads = _Ads());
      break_();
      AdGate.bookOpened();
      await t.pump();
      read(const Duration(minutes: 5));
      await AdGate.show();
      expect(ads.ads, isEmpty);
    }
  });

  testWidgets('an old ad is swapped, and a missing one is tried again',
      (t) async {
    AdGate.bookOpened();
    await t.pump();
    await t.pump(const Duration(minutes: 51)); // Google drops it after an hour
    expect(ads.ads.length, 2);
    expect(ads.ads.first.thrownAway, 1);
    AdGate.bookClosed();

    ads.hasAd = false;
    AdGate.bookOpened();
    await t.pump();
    ads.hasAd = true;
    await t.pump(const Duration(minutes: 3));
    expect(ads.ads.length, 3);
    AdGate.bookClosed();
    await t.pump(const Duration(hours: 2)); // no book open: nothing loads
    expect(ads.ads.length, 3);
  });

  testWidgets('the privacy question never comes up in the middle of reading',
      (t) async {
    ads.consent = false;
    AdGate.bookOpened();
    await t.pump();
    expect(ads.asked, 1);
    await t.pump(const Duration(minutes: 10));
    expect(ads.asked, 1);
    AdGate.bookClosed();
  });

  test('real ads stay off outside the store build', () {
    expect(afterReadingAdId, startsWith('ca-app-pub-3940256099942544/'));
  });

  testWidgets('ad choices are in the settings only where they are needed',
      (t) async {
    final api = await FakeBackend.start();
    api.answers['GET profiles'] = (_) => [
          {'id': myId, 'username': 'reader', 'interests': []}
        ];
    GoogleFonts.breeSerif();
    GoogleFonts.figtree();
    await t.runAsync(() => GoogleFonts.pendingFonts());
    t.view.physicalSize = const Size(1170, 9000);
    t.view.devicePixelRatio = 3;
    addTearDown(t.view.reset);

    Future<void> open() async {
      await t.pumpWidget(
          MaterialApp(key: UniqueKey(), home: const AccountSettingsPage()));
      for (var i = 0; i < 4; i++) {
        await t.runAsync(() => Future.delayed(const Duration(milliseconds: 20)));
        await t.pump(const Duration(milliseconds: 300));
      }
    }

    await open();
    expect(find.text('Blocked people'), findsOneWidget);
    expect(find.text('Ad privacy choices'), findsNothing);

    ads.choices = true;
    await open();
    await t.tap(find.text('Ad privacy choices'));
    expect(ads.changed, 1);
  });
}
