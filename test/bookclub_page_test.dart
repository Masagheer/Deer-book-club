import 'package:deer_bookclub_app/screens/bookclub/current_book_settings_page.dart';
import 'package:deer_bookclub_app/screens/public_profile_page.dart';
import 'package:deer_bookclub_app/widgets/club_page/club_members_tab.dart';
import 'package:deer_bookclub_app/widgets/headers/go_back_header_tab.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';

import 'support/club_page.dart';
import 'support/fake_backend.dart';

void main() {
  late FakeBackend api;

  setUpAll(() async {
    await FakeBackend.start();
    // Fonts that finish loading during a test count as a running animation.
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

  Future<void> tab(WidgetTester t, String name) async {
    await t.tap(find.bySemanticsLabel(RegExp('^$name')));
    await settle(t);
  }

  Future<void> show(WidgetTester t, Finder f) async {
    await t.scrollUntilVisible(f, 200, scrollable: find.byType(Scrollable).first);
    await settle(t, times: 10);
  }

  clubTest('the details tab: links, past books, rules, about, leaving',
      (t) async {
    fillClub(api, role: 'member');
    await openClub(t);
    expect(find.text('Moonlit Readers'), findsOneWidget);
    expect(find.text('Discord'), findsOneWidget);
    expect(find.text('Meet-ups'), findsOneWidget); // the club's own name for it
    expect(find.text('Edit bookclub'), findsNothing);
    expect(find.text('Share bookclub'), findsOneWidget);
    await show(t, find.text('Read to the agreed chapter before we meet'));
    await show(t, find.text('Public, with approval'));
    expect(find.text('English, Bahrain'), findsOneWidget);
    await show(t, find.text('Leave Bookclub'));
    expect(find.text('Delete Bookclub'), findsNothing);
  });

  clubTest('the book tab: my progress, then the others furthest first',
      (t) async {
    fillClub(api, role: 'member');
    await openClub(t);
    await tab(t, 'Current book');
    expect(find.text('House of Hollow'), findsOneWidget);
    expect(find.text('42%'), findsOneWidget);
    expect(find.text('Continue reading'), findsOneWidget);
    expect(find.text('Edit'), findsNothing); // admins only
    await show(t, find.text('DNF Book'));
    final names = t
        .widgetList<ClubMemberRow>(
            find.byType(ClubMemberRow, skipOffstage: false))
        .map((r) => r.member.username);
    expect(names, ['layla.reads', 'omar', 'noor_and_books']);
    expect(find.text('Mark book as Finished'), findsNothing);

    await t.tap(find.text('DNF Book'));
    await settle(t, times: 12);
    await t.tap(find.text('DNF'));
    await settle(t);
    expect(api.calls.where((c) => c.name.contains('dnf')), hasLength(1));
  });

  clubTest('an admin can edit and finish the book', (t) async {
    fillClub(api);
    await openClub(t);
    await tab(t, 'Current book');
    await show(t, find.text('Mark book as Finished'));
    await t.drag(find.byType(NestedScrollView), const Offset(0, 1500));
    await settle(t);
    await t.tap(find.text('Edit'));
    await settle(t);
    expect(find.byType(CurrentBookSettingsPage), findsOneWidget);
  });

  clubTest('no book yet: only admins can upload one', (t) async {
    fillClub(api, role: 'member', book: false);
    await openClub(t);
    await tab(t, 'Current book');
    expect(find.text('No book selected'), findsOneWidget);
    expect(find.text('Upload a book'), findsNothing);
  });

  clubTest('the members tab lists everyone and opens profiles', (t) async {
    fillClub(api);
    await openClub(t);
    await t.tap(find.text('Members')); // the number under the name
    await settle(t);
    expect(find.text('maram (you)'), findsOneWidget);
    expect(find.text('Owner'), findsOneWidget);
    expect(find.text('Admin'), findsOneWidget);
    expect(find.text('Manage members'), findsOneWidget);
    await t.tap(find.text('layla.reads'));
    await settle(t);
    expect(
        t.widget<PublicProfilePage>(find.byType(PublicProfilePage)).userId,
        layla);
  });

  clubTest('pulling down on any tab loads the club again', (t) async {
    fillClub(api);
    await openClub(t);
    for (final name in ['Bookclub details', 'Current book', 'Members']) {
      await tab(t, name);
      api.calls.clear();
      await t.fling(find.byType(NestedScrollView), const Offset(0, 400), 1200);
      await settle(t, times: 50);
      expect(api.calls.map((c) => c.name), contains('bookclubs'), reason: name);
    }
  });

  clubTest('someone who has not joined can ask to, and sees no members',
      (t) async {
    fillClub(api, role: null);
    api.answers['join_bookclub'] = 'pending';
    await openClub(t);
    expect(find.text('Discord'), findsNothing);
    await tab(t, 'Members');
    expect(find.text('Join to see who is in this bookclub.'), findsOneWidget);
    await tab(t, 'Current book');
    expect(find.text('House of Hollow'), findsNothing);
    await t.tap(find.text('Request to join'));
    await settle(t);
    expect(find.text('Request pending'), findsOneWidget);
  });

  clubTest('only the owner and admins share a private club', (t) async {
    fillClub(api, role: 'member', private: true);
    await openClub(t);
    expect(find.text('Share bookclub'), findsNothing);
  });

  for (final (name, size, scale) in [
    ('a small phone', const Size(320, 568), 1.0),
    ('big text', const Size(360, 740), 1.5),
    ('a tablet', const Size(820, 1180), 1.0),
  ]) {
    clubTest('fits on $name', (t) async {
      fillClub(api);
      t.platformDispatcher.textScaleFactorTestValue = scale;
      addTearDown(t.platformDispatcher.clearAllTestValues);
      await openClub(t, size: size);
      // the tabs stay clear of the header when they stick to it
      expect(t.getTopLeft(find.byType(NestedScrollView)).dy,
          greaterThanOrEqualTo(t.getSize(find.byType(GoBackHeaderTab)).height));
      await show(t, find.text('Delete Bookclub'));
      await tab(t, 'Current book');
      await show(t, find.text('Mark book as Finished'));
      await tab(t, 'Members');
    });
  }
}
