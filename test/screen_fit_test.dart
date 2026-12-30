import 'package:deer_bookclub_app/screens/Auth/onboarding_page.dart';
import 'package:deer_bookclub_app/widgets/layout/screen_fit.dart';
import 'package:deer_bookclub_app/widgets/navbar_background.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';

void main() {
  setUpAll(() async {
    TestWidgetsFlutterBinding.ensureInitialized();
    GoogleFonts.breeSerif();
    GoogleFonts.figtree(fontWeight: FontWeight.w500);
    GoogleFonts.figtree(fontWeight: FontWeight.w600);
    await GoogleFonts.pendingFonts();
  });

  /// Shows a page on a screen of [size] with [top] taken by the notch.
  Future<(Rect content, double header, double navbar)> show(
    WidgetTester t,
    Size size, {
    double top = 0,
  }) async {
    t.view.devicePixelRatio = 1;
    t.view.physicalSize = size;
    t.view.padding = FakeViewPadding(top: top);
    addTearDown(t.view.reset);
    late double header;
    await t.pumpWidget(MaterialApp(
      builder: (_, child) => ScreenFit(child: child!),
      home: Builder(builder: (context) {
        header = headerTop(context);
        return const Stack(children: [
          SafeArea(child: SizedBox.expand(key: Key('content'))),
          Positioned(left: 0, right: 0, bottom: 0, child: NavbarBackground()),
        ]);
      }),
    ));
    await t.pumpAndSettle();
    return (
      t.getRect(find.byKey(const Key('content'))),
      header,
      t.getSize(find.byType(NavbarBackground)).height,
    );
  }

  testWidgets('iPad: content in the middle, bar no taller than on a phone',
      (t) async {
    final (content, _, navbar) = await show(t, const Size(1376, 1032));
    expect(content.width, kPageWidth);
    expect(content.center.dx, 1376 / 2);
    expect(navbar, lessThan(150));
  });

  testWidgets('phones use the whole width', (t) async {
    final (content, header, _) = await show(t, const Size(390, 844), top: 47);
    expect(content.width, 390);
    expect(header, 40); // as designed
  });

  testWidgets('the header moves down below a Dynamic Island', (t) async {
    final (content, header, _) = await show(t, const Size(402, 874), top: 62);
    expect(header, 52);
    expect(content.top, 62);
  });

  testWidgets('first page on an iPad: big picture, Skip at the edge',
      (t) async {
    t.view.devicePixelRatio = 1;
    t.view.physicalSize = const Size(1032, 1376);
    addTearDown(t.view.reset);
    await t.pumpWidget(MaterialApp(
      builder: (_, child) => ScreenFit(child: child!),
      home: const OnBoardingPage(),
    ));
    await t.pump();
    final picture = find.byWidgetPredicate((w) =>
        w is Image &&
        w.image is AssetImage &&
        (w.image as AssetImage).assetName.contains('read_together'));
    expect(t.getSize(picture).width, greaterThan(600));
    expect(t.getRect(find.text('Skip')).right, greaterThan(1000));
    expect(t.takeException(), isNull);
  });
}
