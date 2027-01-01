import 'package:deer_bookclub_app/services/audiobook_link.dart';
import 'package:deer_bookclub_app/widgets/club_page/audiobook_row.dart';
import 'package:deer_bookclub_app/widgets/club_page/club_book_editor.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';

import 'support/club_page.dart';
import 'support/fake_backend.dart';

void main() {
  late FakeBackend api;

  setUpAll(() async {
    await FakeBackend.start();
    GoogleFonts.breeSerif();
    GoogleFonts.figtree();
    for (final w in [500, 600, 700]) {
      GoogleFonts.figtree(fontWeight: FontWeight(w));
    }
    await GoogleFonts.pendingFonts();
  });

  setUp(() async {
    api = await FakeBackend.start();
    usePhoneFolder();
  });

  const spotify = 'https://open.spotify.com/show/abc';

  /// The club with a link on its book, which saving changes like the server.
  void fill({String role = 'owner', String? link}) {
    fillClub(api, role: role);
    final reads = api.query.remove('bookclub_books')!;
    api.query['bookclub_books'] = (q) {
      if (q.containsKey('id')) return null; // a write
      final rows = reads(q) as List;
      return q['status'] == 'eq.reading'
          ? [for (final r in rows) {...r as Map, 'audiobook_url': link}]
          : rows;
    };
    api.answers['PATCH bookclub_books'] = (dynamic body) {
      link = (body as Map)['audiobook_url'] as String?;
      return [{'id': bookId}];
    };
  }

  Future<void> bookTab(WidgetTester t) async {
    final tab = find.bySemanticsLabel(RegExp('^Current book'));
    // clear of the navbar on a small phone
    final low = t.getCenter(tab).dy - t.view.physicalSize.height / t.view.devicePixelRatio * .5;
    if (low > 0) {
      await t.drag(find.byType(NestedScrollView), Offset(0, -low - 20));
      await settle(t, times: 15);
    }
    await t.tap(tab);
    await settle(t);
  }

  Future<void> sheet(WidgetTester t) async {
    await t.drag(find.byType(NestedScrollView), const Offset(0, -300));
    await settle(t, times: 15);
    await t.longPress(find.text('Read'));
    await settle(t);
    await t.scrollUntilVisible(find.text('Audiobook link'), 200,
        scrollable: find.byType(Scrollable).first);
    await t.drag(find.byType(NestedScrollView), const Offset(0, -150));
    await settle(t, times: 15);
    await t.tap(find.text('Audiobook link'));
    await settle(t);
  }

  Finder field() => find.widgetWithText(TextFormField, 'Link');
  final removeLink = find.text('Remove the link');

  test('names the site, and only takes web addresses', () {
    for (final (url, name) in [
      (spotify, 'Spotify'),
      ('https://www.audible.co.uk/pd/x', 'Audible'),
      ('https://youtu.be/x', 'YouTube'),
      ('https://www.mylibrary.org/x', 'mylibrary.org'),
      ('https://notspotify.com/x', 'notspotify.com'),
      ('https://spotify.com@evil.com/x', 'evil.com'),
      ('https://audible.evil.com/x', 'audible.evil.com'),
    ]) {
      expect(AudiobookLink.siteName(url), name);
    }
    expect(AudiobookLink.normalize(' librivox.org/x '), 'https://librivox.org/x');
    for (final bad in ['', 'hello', 'a b.com', 'javascript:alert(1)',
        'file:///etc/x.y', 'ftp://a.com', 'https://a.com/${'x' * 500}']) {
      expect(AudiobookLink.normalize(bad), isNull, reason: bad);
    }
  });

  clubTest('no link, no row', (t) async {
    fill(role: 'member');
    await openClub(t);
    await bookTab(t);
    expect(find.text('House of Hollow'), findsWidgets);
    expect(find.byType(AudiobookRow), findsNothing);
  });

  clubTest('a member sees the row and it opens the website', (t) async {
    final opened = <String>[];
    t.binding.defaultBinaryMessenger.setMockMethodCallHandler(
        const MethodChannel('plugins.flutter.io/url_launcher'), (c) async {
      if (c.method == 'launch') opened.add((c.arguments as Map)['url']);
      return true;
    });
    fill(role: 'member', link: spotify);
    await openClub(t);
    await bookTab(t);
    await t.drag(find.byType(NestedScrollView), const Offset(0, -300));
    await settle(t, times: 15);
    expect(t.getSize(find.byType(AudiobookRow)).height,
        greaterThanOrEqualTo(44));
    await t.tap(find.text('Listen on Spotify'));
    await settle(t, times: 5);
    expect(opened, [spotify]);
  });

  clubTest('an admin adds a link, then removes it', (t) async {
    fill(role: 'admin');
    await openClub(t);
    await bookTab(t);
    await sheet(t);
    expect(removeLink, findsNothing);

    await t.enterText(field(), 'hello');
    await settle(t, times: 5);
    expect(find.text('That doesn\'t look like a link'), findsOneWidget);

    await t.enterText(field(), 'open.spotify.com/show/abc');
    await settle(t, times: 5);
    expect(find.text('Members will see "Listen on Spotify".'), findsOneWidget);
    await t.tap(find.text('Save').last);
    await settle(t);
    expect(api.bodies('PATCH', 'bookclub_books').last, {'audiobook_url': spotify});
    // still editing the book, and the row knows the link
    expect(find.byType(CurrentBookEditor), findsOneWidget);
    expect(find.textContaining('Members can listen on Spotify'), findsOneWidget);

    await t.pump(const Duration(seconds: 5));
    await settle(t);
    await t.tap(find.text('Audiobook link'));
    await settle(t);
    await t.tap(removeLink);
    await settle(t);
    expect(api.bodies('PATCH', 'bookclub_books').last, {'audiobook_url': null});
    expect(find.textContaining('Add a website where'), findsOneWidget);
  });

  clubTest('when saving fails the sheet stays and says so', (t) async {
    fill();
    api.answers['PATCH bookclub_books'] = (dynamic _) => throw 'offline';
    await openClub(t);
    await bookTab(t);
    await sheet(t);
    await t.enterText(field(), spotify);
    await settle(t, times: 5);
    await t.tap(find.text('Save').last);
    await settle(t);
    expect(find.textContaining('Couldn\'t save that'), findsOneWidget);
    expect(field(), findsOneWidget);
  });

  clubTest('a long address fits a small phone with big text', (t) async {
    fill(role: 'member', link: 'https://a-very-long-library-name.example.org/x');
    t.platformDispatcher.textScaleFactorTestValue = 1.5;
    addTearDown(t.platformDispatcher.clearAllTestValues);
    await openClub(t, size: const Size(320, 568));
    await bookTab(t);
    await t.scrollUntilVisible(find.byType(AudiobookRow), 200,
        scrollable: find.byType(Scrollable).first);
    expect(t.takeException(), isNull);
  });
}
