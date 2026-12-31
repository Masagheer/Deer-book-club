import 'package:deer_bookclub_app/screens/Auth/auth_page.dart';
import 'package:deer_bookclub_app/screens/Auth/onboarding_page.dart';
import 'package:deer_bookclub_app/services/app_theme.dart';
import 'package:deer_bookclub_app/widgets/buttons/slide_button.dart';
import 'package:deer_bookclub_app/widgets/layout/screen_fit.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:supabase_flutter/supabase_flutter.dart'
    show SignOutScope, Supabase;

import 'support/fake_backend.dart';

void main() {
  setUpAll(() async {
    TestWidgetsFlutterBinding.ensureInitialized();
    // the sign-up page needs it, with nobody signed in yet
    await FakeBackend.start();
    await Supabase.instance.client.auth.signOut(scope: SignOutScope.local);
    GoogleFonts.breeSerif();
    for (final w in [400, 500, 600, 700]) {
      GoogleFonts.figtree(fontWeight: FontWeight(w));
    }
    await GoogleFonts.pendingFonts();
  });

  // the picture never stops moving, so pumpAndSettle would wait forever
  Future<void> wait(WidgetTester t, [double seconds = 2]) async {
    for (var i = 0; i < seconds * 25; i++) {
      await t.pump(const Duration(milliseconds: 40));
    }
  }

  Future<void> open(WidgetTester t,
      {Size size = const Size(390, 844),
      bool dark = false,
      bool still = false}) async {
    t.view.devicePixelRatio = 1;
    t.view.physicalSize = size;
    addTearDown(t.view.reset);
    await t.pumpWidget(MaterialApp(
      theme: dark ? AppTheme.dark : AppTheme.light,
      builder: (context, child) => MediaQuery(
        data: MediaQuery.of(context).copyWith(disableAnimations: still),
        child: ScreenFit(child: child!),
      ),
      home: const OnBoardingPage(),
    ));
    await wait(t, .4);
  }

  final first = find.textContaining('See how far your friends are');
  final second = find.textContaining('Highlight a line');
  final third = find.textContaining('Keep your streak alive');
  final bar = find.byType(SlideButton);
  Future<void> slide(WidgetTester t, double by) async {
    await t.timedDragFrom(t.getTopLeft(bar) + const Offset(30, 30),
        Offset(by, 0), const Duration(milliseconds: 400));
    await wait(t);
  }

  testWidgets('sliding the button goes through all three, then to sign up',
      (t) async {
    await open(t);
    expect(first, findsOneWidget);
    await slide(t, 270);
    expect(second, findsOneWidget);
    expect(first, findsNothing);
    await slide(t, 270);
    expect(third, findsOneWidget);
    expect(find.text('Slide to get started'), findsOneWidget);
    await slide(t, 270);
    expect(find.byType(AuthPage), findsOneWidget);
    expect(find.byType(OnBoardingPage), findsNothing);
  });

  testWidgets('letting go too early stays on the slide', (t) async {
    await open(t);
    await slide(t, 80);
    expect(first, findsOneWidget);
  });

  testWidgets('swiping the picture goes forward and back', (t) async {
    await open(t);
    const middle = Offset(195, 450);
    await t.flingFrom(middle, const Offset(-150, 0), 900);
    await wait(t);
    expect(second, findsOneWidget);
    await t.flingFrom(middle, const Offset(150, 0), 900);
    await wait(t);
    expect(first, findsOneWidget);
  });

  testWidgets('a tap works too, and Skip leaves at once', (t) async {
    await open(t);
    await t.tap(bar);
    await wait(t);
    expect(second, findsOneWidget);
    await t.tap(find.text('Skip'));
    await wait(t);
    expect(find.byType(AuthPage), findsOneWidget);
  });

  testWidgets('a screen reader can continue', (t) async {
    final handle = t.ensureSemantics();
    await open(t);
    expect(find.bySemanticsLabel('Continue'), findsOneWidget);
    handle.dispose();
  });

  testWidgets('with less motion the slides change without moving', (t) async {
    await open(t, still: true);
    await t.tap(bar);
    await t.pump();
    await t.pump(const Duration(milliseconds: 40));
    await t.pump(const Duration(milliseconds: 40));
    expect(second, findsOneWidget);
    expect(first, findsNothing);
  });

  for (final size in const [
    Size(320, 568), Size(360, 640), Size(412, 915), //
    Size(820, 1180), Size(1376, 1032),
  ]) {
    testWidgets('fits a ${size.width} by ${size.height} screen', (t) async {
      await open(t, size: size, dark: size.width == 412);
      for (final words in [first, second, third]) {
        final screen = Offset.zero & size;
        final text = t.getRect(words), button = t.getRect(bar);
        expect(screen.contains(text.topLeft), isTrue);
        expect(screen.contains(button.bottomRight), isTrue);
        expect(text.top, greaterThan(t.getRect(find.text('Skip')).bottom));
        expect(t.takeException(), isNull);
        if (words != third) await t.tap(bar);
        await wait(t, 3);
      }
    });
  }
}
