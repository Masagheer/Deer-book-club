import 'package:deer_bookclub_app/screens/public_profile_page.dart';
import 'package:deer_bookclub_app/widgets/club_page/club_book_editor.dart';
import 'package:deer_bookclub_app/widgets/club_page/club_members_tab.dart';
import 'package:deer_bookclub_app/widgets/headers/go_back_header_tab.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';

import 'package:shared_preferences/shared_preferences.dart';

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

  /// Moves the page up, clear of the navbar.
  Future<void> up(WidgetTester t, double by) async {
    await t.drag(find.byType(NestedScrollView), Offset(0, -by));
    await settle(t, times: 15);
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

  clubTest('the book tab: my progress, then where everyone is', (t) async {
    fillClub(api, role: 'member');
    await openClub(t);
    expect(find.text('3'), findsOneWidget); // completed, without the dropped one
    await tab(t, 'Current book');
    expect(find.text('House of Hollow'), findsOneWidget);
    expect(find.text('42%'), findsOneWidget);
    expect(find.text('Continue Reading'), findsOneWidget);
    expect(find.text('Edit'), findsNothing); // admins only
    await up(t, 300);
    await t.longPress(find.text('Read'));
    await settle(t);
    expect(find.byType(CurrentBookEditor), findsNothing);

    await show(t, find.text('DNF Book'));
    final names = t
        .widgetList<ClubMemberRow>(
            find.byType(ClubMemberRow, skipOffstage: false))
        .map((r) => r.member.username);
    expect(names, ['omar', 'layla.reads', 'noor_and_books', 'yusuf']);
    expect(find.text('1 finished, 2 reading, 1 not started, 1 DNF'),
        findsOneWidget);
    expect(find.text('Hasn\'t started yet'), findsOneWidget);
    expect(find.text('Doesn\'t want to read this one'), findsOneWidget);

    await t.tap(find.text('DNF Book'));
    await settle(t, times: 12);
    await t.tap(find.text('DNF').last);
    await settle(t);
    expect(api.calls.where((c) => c.name == 'mark_dnf'), hasLength(1));
  });

  clubTest('someone who pressed DNF sees that, and no second DNF', (t) async {
    fillClub(api, role: 'member');
    api.answers['bookclub_book_progress'] = [
      {'user_id': myId, 'progress': .2, 'dnf_at': '2026-12-21T10:00:00Z'},
    ];
    await openClub(t);
    await tab(t, 'Current book');
    await show(t, find.textContaining('You marked this book as DNF'));
    await t.drag(find.byType(NestedScrollView), const Offset(0, -2000));
    await settle(t);
    expect(find.text('DNF Book'), findsNothing);
  });

  clubTest('holding the cover opens edit mode, and a new title is saved',
      (t) async {
    fillClub(api);
    api.answers['PATCH bookclub_books'] = [{'id': bookId}];
    // the page's own query answers reads, not writes
    final reads = api.query.remove('bookclub_books')!;
    api.query['bookclub_books'] =
        (q) => q.containsKey('id') ? null : reads(q);
    await openClub(t);
    await tab(t, 'Current book');
    await up(t, 300);
    await t.longPress(find.text('Read'));
    await settle(t);
    expect(find.byType(CurrentBookEditor), findsOneWidget);

    await t.enterText(find.byType(TextFormField), '');
    await settle(t, times: 5);
    expect(find.text('Book name must not be empty'), findsOneWidget);
    await t.enterText(find.byType(TextFormField), 'House of Hollow 2');
    await settle(t, times: 5);

    // what was typed survives a look at another tab
    await tab(t, 'Members');
    await tab(t, 'Current book');
    expect(find.text('House of Hollow 2'), findsOneWidget);

    // back asks before losing it, and stays on the page
    await t.binding.handlePopRoute();
    await settle(t);
    expect(find.text('Leave without saving?'), findsOneWidget);
    await t.tap(find.text('Keep editing'));
    await settle(t);

    await t.tap(find.text('Save'));
    await settle(t);
    expect(api.bodies('PATCH', 'bookclub_books').single,
        {'title': 'House of Hollow 2'});
    expect(find.byType(CurrentBookEditor), findsNothing);
  });

  for (final (row, yes, call) in [
    ('Mark as finished', 'Finish', 'complete_book'),
    ('DNF for everyone', 'Drop it', 'drop_book'),
    ('Remove the book', 'Remove', 'delete-bookclub-book'),
  ]) {
    clubTest('edit mode: $row asks first', (t) async {
      fillClub(api);
      api.answers[call] = {'ok': true};
      await openClub(t);
      await tab(t, 'Current book');
      await t.tap(find.text('Edit'));
      await settle(t);
      await show(t, find.text(row));
      await up(t, 200);
      await t.tap(find.text(row));
      await settle(t, times: 12);
      expect(api.calls.where((c) => c.name == call), isEmpty);
      await t.tap(find.text(yes));
      await settle(t);
      expect(api.calls.where((c) => c.name == call), hasLength(1));
      expect(find.byType(CurrentBookEditor), findsNothing);
    });
  }

  clubTest('back leaves edit mode, not the page', (t) async {
    fillClub(api);
    await openClub(t);
    await tab(t, 'Current book');
    await t.tap(find.text('Edit'));
    await settle(t);
    await t.binding.handlePopRoute();
    await settle(t);
    expect(find.byType(CurrentBookEditor), findsNothing);
    expect(find.text('Continue Reading'), findsOneWidget);
  });

  clubTest('no book yet: only admins can upload one', (t) async {
    fillClub(api, role: 'member', book: false);
    await openClub(t);
    await tab(t, 'Current book');
    expect(find.text('No book selected'), findsOneWidget);
    expect(find.text('Upload a book'), findsNothing);
  });

  for (final (row, text) in [
    ({'progress': 1.0, 'finished_at': '2026-12-20T10:00:00Z'},
        'You finished Misery!'),
    ({'progress': .3, 'dnf_at': '2026-12-20T10:00:00Z'},
        'Your bookclub finished Misery'),
    (null, 'Your bookclub finished Misery'),
  ]) {
    clubTest('after a book: "$text" for $row', (t) async {
      fillClub(api, role: 'member', book: false);
      api.query['bookclub_books'] = (q) => q['status'] == 'eq.reading'
          ? []
          : [
              {
                'id': bookId,
                'bookclub_id': clubId,
                'title': 'Misery',
                'author': 'Stephen King',
                'status': 'completed',
                'source': 'app',
                'created_at': '2026-12-03T10:00:00Z',
                'completed_at': '2026-12-21T10:00:00Z',
              },
            ];
      api.query['bookclub_book_progress'] = (q) => [
            // only my own row may decide what I read
            if (q['user_id'] != 'eq.$myId')
              {
                'user_id': omar,
                'bookclub_book_id': bookId,
                'progress': 1.0,
                'finished_at': '2026-12-20T10:00:00Z',
              },
            if (row != null)
              {'user_id': myId, 'bookclub_book_id': bookId, ...row},
          ];
      // the rating question has its own tests
      SharedPreferences.setMockInitialValues(
          {'rating_asked_$bookId': true, 'save_asked_$bookId': true});
      await openClub(t);
      await tab(t, 'Current book');
      expect(find.text(text), findsOneWidget);
    });
  }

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
      await show(t, find.text('DNF Book'));
      await t.drag(find.byType(NestedScrollView), const Offset(0, 3000));
      await settle(t);
      await up(t, t.getCenter(find.text('Edit')).dy - size.height * .45);
      await t.tap(find.text('Edit'));
      await settle(t);
      await show(t, find.text('Remove the book'));
      await tab(t, 'Members');
    });
  }
}
