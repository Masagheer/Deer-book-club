import 'dart:async';
import 'dart:convert';

import 'package:deer_bookclub_app/models/book.dart';
import 'package:deer_bookclub_app/models/discovery_options.dart';
import 'package:deer_bookclub_app/screens/Onboarding/goodreads/goodreads_shelf_page.dart';
import 'package:deer_bookclub_app/screens/bookclub/completion/add_past_book_page.dart';
import 'package:deer_bookclub_app/screens/epub/reader/models/reader_models.dart';
import 'package:deer_bookclub_app/screens/epub/reader/models/reader_settings.dart';
import 'package:deer_bookclub_app/screens/epub/reader/search/search_page.dart';
import 'package:deer_bookclub_app/widgets/Fields/app_search_bar.dart';
import 'package:deer_bookclub_app/widgets/Fields/search_bar.dart';
import 'package:deer_bookclub_app/widgets/Fields/select_field.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

import 'support/fake_backend.dart';

final _x = find.bySemanticsLabel('Clear search');

Future<void> show(WidgetTester t, Widget page) async {
  await t.pumpWidget(MaterialApp(home: page));
  await t.pump(const Duration(milliseconds: 500));
}

void main() {
  setUpAll(() async {
    await FakeBackend.start();
    // Fonts that finish loading during a test count as a running animation.
    GoogleFonts.breeSerif();
    GoogleFonts.figtree();
    for (final w in [500, 600, 700, 800]) {
      GoogleFonts.figtree(fontWeight: FontWeight(w));
    }
    await GoogleFonts.pendingFonts();
  });

  testWidgets('library: X appears while typing, clears, filter returns', (
    t,
  ) async {
    final searches = <(String, int)>[];
    await show(
      t,
      Scaffold(
        body: CustomBookSearchBar(
          placeholder: 'Search your Library',
          filter: true,
          books: [
            Book(path: '', title: 'Emma', author: 'Austen'),
            Book(path: '', title: 'Dune', author: 'Herbert'),
          ],
          onSearch: (word, found) => searches.add((word, found.length)),
        ),
      ),
    );
    expect(find.byType(Image), findsOneWidget); // the filter button
    expect(_x, findsNothing);

    await t.enterText(find.byType(TextField), 'dune');
    await t.pump();
    expect(find.byType(Image), findsNothing);
    await t.tap(_x);
    await t.pump();
    expect(searches, [('dune', 1), ('', 0)]);
    expect(find.text('dune'), findsNothing);
    expect(find.byType(Image), findsOneWidget);
  });

  testWidgets('bookclubs: waits for a pause, but clears right away', (t) async {
    final searches = <String>[];
    await show(
      t,
      Scaffold(
        body: CustomBookclubSearchBar(
          placeholder: 'Search',
          onSearch: searches.add,
        ),
      ),
    );
    await t.enterText(find.byType(TextField), 'mo');
    await t.pump(const Duration(milliseconds: 100));
    await t.enterText(find.byType(TextField), 'moon');
    await t.pump(const Duration(milliseconds: 100));
    expect(searches, isEmpty);
    await t.pump(const Duration(milliseconds: 400));
    expect(searches, ['moon']);
    await t.tap(_x);
    expect(searches, ['moon', '']);
    await t.pump(const Duration(seconds: 1));
    expect(searches, ['moon', '']);
  });

  testWidgets('past book: clearing drops an answer that arrives late', (
    t,
  ) async {
    final answer = Completer<http.Response>();
    await http.runWithClient(() async {
      await show(t, const AddPastBookPage(bookclubId: 'c1'));
      await t.enterText(find.byType(AppSearchBar), 'emma');
      await t.pump(const Duration(milliseconds: 500));
      expect(find.byType(LinearProgressIndicator), findsOneWidget);
      await t.tap(_x);
      await t.pump(const Duration(milliseconds: 500));
      expect(find.byType(LinearProgressIndicator), findsNothing);
      answer.complete(
        http.Response(
          jsonEncode({
            'docs': [
              {'key': '/works/1', 'title': 'Emma', 'author_name': ['Austen']},
            ],
          }),
          200,
        ),
      );
      await t.pump(const Duration(milliseconds: 100));
      expect(find.text('Emma'), findsNothing);
    }, () => MockClient((_) => answer.future));
  });

  testWidgets('language list: search and clear', (t) async {
    await show(
      t,
      Scaffold(
        body: SelectField(
          label: 'Language',
          sheetTitle: 'Language',
          sheetSubtitle: 'Pick one',
          options: const [PickOption('en', 'English'), PickOption('fr', 'French')],
          value: null,
          onChanged: (_) {},
        ),
      ),
    );
    await t.tap(find.text('Choose'));
    await t.pumpAndSettle();
    await t.enterText(find.byType(AppSearchBar), 'fre');
    await t.pump();
    expect(find.text('English'), findsNothing);
    await t.tap(_x);
    await t.pump();
    expect(find.text('English'), findsOneWidget);
  });

  testWidgets('goodreads shelf uses the shared search bar', (t) async {
    await show(t, const GoodreadsShelfPage());
    expect(find.byType(AppSearchBar), findsOneWidget);
  });

  testWidgets('reader: finds words and clears, in the dark theme', (t) async {
    const palette = ReaderPalette(
      background: Color(0xFF000000),
      bar: Color(0xFF161616),
      text: Color(0xFFE6E6E6),
      muted: Color(0xFF8A8A8A),
      track: Color(0xFF3A3A3A),
    );
    final queries = <String>[];
    await show(
      t,
      ReaderSearchPage(
        palette: palette,
        chapters: <ReaderChapter>[],
        pages: const [],
        sectionOf: (_) => '',
        initialQuery: 'deer',
        onQuery: queries.add,
      ),
    );
    expect(find.text('No results'), findsOneWidget);
    expect(t.widget<TextField>(find.byType(TextField)).style!.color, palette.text);
    await t.tap(_x);
    await t.pump(const Duration(milliseconds: 400));
    expect(queries, ['']);
    expect(find.text('Type at least 2 letters'), findsOneWidget);
  });
}
