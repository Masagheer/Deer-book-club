import 'dart:io';
import 'dart:ui' as ui;

import 'package:deer_bookclub_app/models/book.dart';
import 'package:deer_bookclub_app/screens/bookclub/completion/add_past_book_page.dart';
import 'package:deer_bookclub_app/screens/bookclub/completion/rating_page.dart';
import 'package:deer_bookclub_app/widgets/buttons/gradient_button.dart';
import 'package:deer_bookclub_app/widgets/headers/go_back_header_tab.dart';
import 'package:deer_bookclub_app/services/app_theme.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';

import 'support/fake_backend.dart';

final _book = Book(path: '', title: 'Misery', author: 'Stephen King', id: 'b');

/// Set SHOTS to a folder to also save pictures of the pages.
final _shots = Platform.environment['SHOTS'];

void main() {
  setUpAll(() async {
    await FakeBackend.start();
    GoogleFonts.breeSerif();
    for (final w in [400, 500, 600, 700]) {
      GoogleFonts.figtree(fontWeight: FontWeight(w));
    }
    await GoogleFonts.pendingFonts();
    final icons = Platform.environment['ICONS']; // font file, for the pictures
    if (icons != null) {
      final bytes = File(icons).readAsBytesSync();
      await (FontLoader('MaterialIcons')
            ..addFont(Future.value(ByteData.sublistView(bytes))))
          .load();
    }
  });

  Future<bool?> Function() open(WidgetTester t, {required bool prompted}) {
    late BuildContext context;
    t.view.physicalSize = const Size(780, 1720);
    t.view.devicePixelRatio = 2;
    t.view.padding = const FakeViewPadding(top: 64, bottom: 32);
    addTearDown(t.view.reset);
    bool? result;
    return () async {
      await t.pumpWidget(RepaintBoundary(
        child: MaterialApp(
          debugShowCheckedModeBanner: false,
          theme: AppTheme.dark,
          home: Builder(builder: (c) {
            context = c;
            return const Scaffold(body: Text('before'));
          }),
        ),
      ));
      showRatingPage(context, _book, finished: false, prompted: prompted)
          .then((v) => result = v);
      await t.pumpAndSettle();
      return result;
    };
  }

  Future<void> shot(WidgetTester t, String name) async {
    if (_shots == null) return;
    await t.runAsync(() async {
      for (final e in find.byType(Image).evaluate()) {
        await precacheImage((e.widget as Image).image, e);
      }
    });
    await t.pumpAndSettle();
    final box = t.renderObject<RenderRepaintBoundary>(
        find.byType(RepaintBoundary).first);
    await t.runAsync(() async {
      final image = await box.toImage(pixelRatio: 2);
      final png = await image.toByteData(format: ui.ImageByteFormat.png);
      File('$_shots/$name.png').writeAsBytesSync(png!.buffer.asUint8List());
    });
  }

  testWidgets('rating page: Go Back like every page, no Skip when I opened it',
      (t) async {
    await open(t, prompted: false)();
    expect(find.byType(GoBackHeaderTab), findsOneWidget);
    expect(find.text('Skip'), findsNothing);
    expect(t.getSize(find.byType(GradientButton)).height, 50);
    await shot(t, 'rating-empty');

    // nothing happens before a star is chosen
    await t.tap(find.text('Done'));
    await t.pumpAndSettle();
    expect(find.text('Done'), findsOneWidget);

    await t.tap(find.byIcon(Icons.star_outline_rounded).at(3));
    await t.pumpAndSettle();
    await shot(t, 'rating-four');

    await t.tap(find.text('Go Back'));
    await t.pumpAndSettle();
    expect(find.text('before'), findsOneWidget);
  });

  testWidgets('rating page: Go Back and Skip when the app asks', (t) async {
    await open(t, prompted: true)();
    expect(find.text('Go Back'), findsOneWidget);
    await shot(t, 'rating-asked');
    await t.tap(find.text('Skip'));
    await t.pumpAndSettle();
    expect(find.text('before'), findsOneWidget);
  });

  testWidgets('add a past book: same header and button', (t) async {
    t.view.physicalSize = const Size(780, 1720);
    t.view.devicePixelRatio = 2;
    t.view.padding = const FakeViewPadding(top: 64, bottom: 32);
    addTearDown(t.view.reset);
    await t.pumpWidget(RepaintBoundary(
      child: MaterialApp(
        debugShowCheckedModeBanner: false,
        theme: AppTheme.dark,
        home: const AddPastBookPage(bookclubId: 'c'),
      ),
    ));
    await t.pumpAndSettle();
    await shot(t, 'add-search');
    await t.tap(find.textContaining('Add it manually'));
    await t.pumpAndSettle();
    expect(t.getSize(find.byType(GradientButton)).height, 50);
    await shot(t, 'add-form');

    await t.tap(find.text('Go Back')); // back to the search first
    await t.pumpAndSettle();
    expect(find.textContaining('Add it manually'), findsOneWidget);
  });

  test('every long button is the shared one', () {
    final own = RegExp(r'height: 5\d,[\s\S]{0,60}child: (Filled|Elevated)Button\(');
    final odd = [
      for (final f in Directory('lib').listSync(recursive: true))
        if (f is File &&
            f.path.endsWith('.dart') &&
            !f.path.contains('widgets/buttons') &&
            own.hasMatch(f.readAsStringSync()))
          f.path,
    ];
    expect(odd, isEmpty);
  });
}
