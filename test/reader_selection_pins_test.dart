import 'dart:io';

import 'package:deer_bookclub_app/models/book.dart';
import 'package:deer_bookclub_app/screens/epub/epub_reader_page.dart';
import 'package:deer_bookclub_app/screens/epub/reader/widgets/animated_bar.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'support/club_page.dart' show settle;
import 'support/epub_file.dart';
import 'support/fake_backend.dart';

/// The drop-shaped pins Flutter draws at the ends of selected text.
int pins(WidgetTester t) => find
    .byWidgetPredicate((w) => '${w.runtimeType}' == '_SelectionHandleOverlay')
    .evaluate()
    .where(
      (e) => t
          .widgetList<FadeTransition>(
            find.descendant(
              of: find.byWidget(e.widget),
              matching: find.byType(FadeTransition),
            ),
          )
          .any((f) => f.opacity.value > 0),
    )
    .length;

bool barsShown(WidgetTester t) =>
    t.widgetList<AnimatedBar>(find.byType(AnimatedBar)).first.visible;

void main() {
  late Directory temp;

  setUpAll(() async {
    TestWidgetsFlutterBinding.ensureInitialized();
    GoogleFonts.breeSerif();
    for (final w in [400, 500, 600, 700, 800]) {
      GoogleFonts.figtree(fontWeight: FontWeight(w));
    }
    await GoogleFonts.pendingFonts();
    temp = Directory.systemTemp.createTempSync('pins');
    File('${temp.path}/deer.epub').writeAsBytesSync(epubFile(prose()));
  });
  tearDownAll(() => temp.deleteSync(recursive: true));

  void readerTest(
    String name,
    Future<void> Function(WidgetTester t) body,
  ) => testWidgets(
    name,
    (t) async {
      t.view
        ..physicalSize = const Size(390, 844)
        ..devicePixelRatio = 1;
      addTearDown(t.view.reset);
      // as on a phone; Flutter only clears a selection while the app is open
      t.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      await t.runAsync(FakeBackend.start);
      SharedPreferences.setMockInitialValues({});
      await t.pumpWidget(
        MaterialApp(
          home: EpubReaderPage(
            book: Book(
              path: '${temp.path}/deer.epub',
              title: 'The Quiet Deer',
              author: 'A. Writer',
            ),
          ),
        ),
      );
      await settle(t);
      expect(find.byType(SelectableText), findsWidgets);
      await body(t);
      await t.pumpWidget(const SizedBox());
      await t.runAsync(Supabase.instance.client.removeAllChannels);
      await t.pump(const Duration(minutes: 1));
    },
    variant: const TargetPlatformVariant({
      TargetPlatform.android,
      TargetPlatform.iOS,
    }),
  );

  // in the middle of the page, on a word
  const first = Offset(180, 260);
  const second = Offset(180, 520);

  readerTest('tapping the page never leaves a pin behind', (t) async {
    for (final at in [first, second, second, first]) {
      final before = barsShown(t);
      await t.tapAt(at);
      await settle(t, times: 15);
      expect(barsShown(t), !before);
      expect(pins(t), 0, reason: 'after a tap at $at');
    }
    if (!barsShown(t)) {
      await t.tapAt(first);
      await settle(t, times: 15);
    }
    await t.tap(find.byIcon(Icons.menu_book_rounded).first);
    await settle(t, times: 15);
    expect(find.text('Bookmarks'), findsOneWidget);
    expect(pins(t), 0);

    // closing it gives the page its focus back, not a pin
    await t.tapAt(const Offset(10, 400));
    await settle(t, times: 15);
    expect(find.text('Bookmarks'), findsNothing);
    expect(pins(t), 0);
  });

  readerTest('selecting shows pins, which go with the selection', (t) async {
    await t.longPressAt(first);
    await settle(t, times: 15);
    expect(pins(t), 2);

    await t.tapAt(const Offset(386, 260)); // the margin
    await settle(t, times: 15);
    expect(pins(t), 0);

    // the side menu
    if (!barsShown(t)) {
      await t.tapAt(first);
      await settle(t, times: 15);
    }
    await t.longPressAt(first);
    await settle(t, times: 15);
    expect(pins(t), 2);
    await t.tap(find.byIcon(Icons.menu_book_rounded).first);
    await settle(t, times: 15);
    expect(find.text('Bookmarks'), findsOneWidget);
    expect(pins(t), 0);
    await t.tapAt(const Offset(10, 400));
    await settle(t, times: 15);
    expect(pins(t), 0);
  });

  readerTest('a sheet opened from the selection covers no pins', (t) async {
    await t.longPressAt(first);
    await settle(t, times: 15);
    await t.tap(find.byIcon(Icons.note_add_outlined));
    await settle(t, times: 15);
    expect(find.byType(BottomSheet), findsOneWidget);
    expect(pins(t), 0);

    Navigator.of(t.element(find.byType(BottomSheet))).pop();
    await settle(t, times: 15);
    expect(find.byType(BottomSheet), findsNothing);
    expect(pins(t), 0);
  });
}
