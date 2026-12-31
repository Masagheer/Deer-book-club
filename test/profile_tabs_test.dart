import 'dart:io';
import 'dart:ui' show instantiateImageCodec;

import 'package:deer_bookclub_app/models/profile_models.dart';
import 'package:deer_bookclub_app/screens/Account/account.dart';
import 'package:deer_bookclub_app/screens/Account/account_settings.dart';
import 'package:deer_bookclub_app/screens/bookclub/bookclub_details_page.dart';
import 'package:deer_bookclub_app/screens/bookclub/bookclubs_page.dart';
import 'package:deer_bookclub_app/screens/public_profile_page.dart';
import 'package:deer_bookclub_app/services/app_theme.dart';
import 'package:deer_bookclub_app/services/image_cache.dart';
import 'package:deer_bookclub_app/widgets/avatars/user_avatar.dart';
import 'package:deer_bookclub_app/widgets/cards/bookclub_card.dart';
import 'package:deer_bookclub_app/widgets/popups/bookclub_join_popup.dart';
import 'package:deer_bookclub_app/widgets/popups/bookclub_popup.dart';
import 'package:deer_bookclub_app/widgets/profile/profile_tiles.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:supabase_flutter/supabase_flutter.dart' show Supabase;

import 'support/club_page.dart';
import 'support/fake_backend.dart';

/// Set SHOTS to a folder to save pictures of the pages there.
final shots = Platform.environment['SHOTS'];

String pic(String name) => 'http://pictures/$name';

/// Puts the app's own pictures where downloaded ones are kept.
Future<void> havePictures() async {
  for (final name in [
    for (var i = 2; i < 8; i++) 'bookcover$i.png',
    'bookcover.png',
  ]) {
    final bytes = File('assets/$name').readAsBytesSync();
    for (final width in [360, 400]) {
      final codec = await instantiateImageCodec(bytes, targetWidth: width);
      final image = (await codec.getNextFrame()).image;
      final key =
          await netImage(pic(name), width: width).obtainKey(ImageConfiguration.empty);
      imageCache.putIfAbsent(
        key,
        () => OneFrameImageStreamCompleter(
          SynchronousFuture(ImageInfo(image: image)),
        ),
      );
    }
  }
}

Map<String, dynamic> club(String name, {String? picture, String? book}) => {
  'id': name,
  'name': name,
  'image_url': picture == null ? null : pic(picture),
  'book_title': book,
};

Map<String, dynamic> read(String title, String cover, {num? stars, String? clubs}) => {
  'title': title,
  'author': 'Someone',
  'cover_url': pic(cover),
  'rating': stars,
  'date_read': '2026-12-20',
  'pages': 320,
  'club_names': clubs,
};

Map<String, dynamic> reading(String title, String cover, double done, String club) => {
  'book_id': title,
  'title': title,
  'author': 'Someone',
  'cover_url': pic(cover),
  'progress': done,
  'bookclub_id': club,
  'bookclub_name': club,
};

void main() {
  setUpAll(() async {
    TestWidgetsFlutterBinding.ensureInitialized();
    GoogleFonts.breeSerif();
    for (final w in [400, 500, 600, 700, 800]) {
      GoogleFonts.figtree(fontWeight: FontWeight(w));
    }
    await GoogleFonts.pendingFonts();
    final icons = File('${Platform.environment['FLUTTER_ROOT']}/bin/cache/'
        'artifacts/material_fonts/MaterialIcons-Regular.otf');
    if (shots != null && icons.existsSync()) {
      final bytes = icons.readAsBytesSync();
      await (FontLoader('MaterialIcons')
            ..addFont(Future.value(ByteData.sublistView(bytes))))
          .load();
    }
  });

  Future<FakeBackend> open(
    WidgetTester t,
    Widget page, {
    bool dark = false,
    double width = 390,
  }) async {
    usePhoneFolder(); // where downloaded pictures are kept
    final api = (await t.runAsync(FakeBackend.start))!;
    await t.runAsync(havePictures);
    api.answers.addAll({
      'get_public_profile': [
        {'username': 'maram', 'avatar_url': 'pfp2', 'created_at': '2026-03-12T10:00:00Z'},
      ],
      'get_profile_read_books': [
        read('Misery', 'bookcover2.png', stars: 5, clubs: 'Lovely books'),
        read('One Dark Window', 'bookcover.png', stars: 4.5),
        read('House of Hollow', 'bookcover4.png', stars: 4, clubs: 'Axe and love'),
        read('Rat Queens', 'bookcover3.png', clubs: 'Lovely books, Axe and love'),
      ],
      'get_profile_reading_books': [
        reading('The Likeness', 'bookcover5.png', .42, 'Lovely books'),
        reading('You Like It Darker', 'bookcover6.png', 0, 'Axe and love'),
      ],
      'get_public_profile_bookclubs': [
        club('Lovely books', picture: 'bookcover7.png', book: 'The Likeness'),
        club('Axe and love', book: 'You Like It Darker'),
        club('Moonlit Readers of the Old Harbour Library and its Garden',
            picture: 'bookcover3.png', book: 'Misery'),
        club('Quiet corner'),
      ],
    });
    t.view.physicalSize = Size(width, 844) * 2;
    t.view.devicePixelRatio = 2;
    addTearDown(t.view.reset);
    await t.pumpWidget(MaterialApp(
      key: UniqueKey(),
      debugShowCheckedModeBanner: false,
      theme: dark ? AppTheme.dark : AppTheme.light,
      home: page,
    ));
    await settle(t);
    return api;
  }

  Future<void> tab(WidgetTester t, IconData icon) async {
    await t.tap(find.widgetWithIcon(Tab, icon));
    await settle(t);
  }

  /// Leaves the page, with the live updates and timers it started.
  Future<void> close(WidgetTester t) async {
    await t.pumpWidget(const SizedBox());
    await t.runAsync(Supabase.instance.client.removeAllChannels);
    await t.pump(const Duration(minutes: 1));
  }

  Future<void> shot(WidgetTester t, String name) async {
    if (shots == null) return;
    await expectLater(
        find.byType(MaterialApp), matchesGoldenFile('$shots/$name.png'));
  }

  testWidgets('bookclubs are the same rows as on the Bookclubs page', (t) async {
    for (final dark in [false, true]) {
      final mode = dark ? 'dark' : 'light';
      await open(t, const AccountDetailsPage(), dark: dark);
      await tab(t, Icons.groups_rounded);
      expect(find.byType(BookclubCard), findsNWidgets(4));
      expect(find.text('1 book currently being read'), findsNWidgets(3));
      expect(find.text('0 books currently being read'), findsOneWidget);
      await shot(t, 'clubs-$mode');
      await close(t);
    }
  });

  testWidgets('a bookclub card sinks when tapped, also by a quick tap', (t) async {
    var taps = 0;
    await t.pumpWidget(MaterialApp(
      home: Center(
        child: BookclubCard(name: 'Quiet', imageUrl: null, onTap: () => taps++),
      ),
    ));
    double scale() => t
        .widget<ScaleTransition>(find.descendant(
            of: find.byType(BookclubCard), matching: find.byType(ScaleTransition)))
        .scale
        .value;
    await t.tap(find.text('Quiet'));
    await t.pump();
    await t.pump(const Duration(milliseconds: 90));
    expect((taps, scale() < .96), (1, true));
    await t.pumpAndSettle();
    expect(scale(), 1);
  });

  testWidgets('on someone\'s profile, a new bookclub opens the join popup and '
      'your own opens its page', (t) async {
    for (final member in [false, true]) {
      final api = await open(t, const PublicProfilePage(userId: layla));
      api.answers['get_bookclub_card'] = [
        {
          'id': 'Quiet corner',
          'name': 'Quiet corner',
          'bio': 'Tea and long books',
          'owner_id': layla,
          'owner_username': 'layla',
          'created_at': '2026-03-12T10:00:00Z',
          'member_count': 2,
          'completed_count': 3,
          'is_member': member,
          'is_private': false,
          'approval_required': true,
        },
      ];
      await tab(t, Icons.groups_rounded);
      await t.tap(find.text('Quiet corner'));
      await settle(t);
      expect(find.byType(BookclubJoinPopup), member ? findsNothing : findsOneWidget);
      expect(find.byType(BookclubDetailsPage), member ? findsOneWidget : findsNothing);
      if (!member) await shot(t, 'join');
      await close(t);
    }
  });

  testWidgets('the Bookclubs page counts the books being read', (t) async {
    final api = await open(t, const SizedBox());
    api.answers['bookclub_members'] = [
      for (final (name, books) in [('Lovely books', 1), ('Axe and love', 0)])
        {
          'role': 'owner',
          'bookclubs': {
            'id': name,
            'name': name,
            'image_url': null,
            'owner_id': myId,
            'created_at': '2026-01-01T00:00:00Z',
            'bookclub_books': [for (var i = 0; i < books; i++) {'id': '$i'}],
          },
        },
    ];
    await t.pumpWidget(MaterialApp(
        debugShowCheckedModeBanner: false,
        theme: AppTheme.light, home: const BookclubPage()));
    await settle(t);
    expect(find.text('1 book currently being read'), findsOneWidget);
    expect(find.text('0 books currently being read'), findsOneWidget);
    await shot(t, 'bookclubs-page');
    await close(t);
  });

  testWidgets('the delete account popup shows my picture', (t) async {
    final api = await open(t, const SizedBox());
    api.answers['profiles'] = [
      {'id': myId, 'username': 'maram', 'avatar_url': 'pfp2'},
    ];
    await t.pumpWidget(MaterialApp(
        debugShowCheckedModeBanner: false,
        theme: AppTheme.light, home: const AccountSettingsPage()));
    await settle(t);
    await t.scrollUntilVisible(find.text('Delete Account'), 300,
        scrollable: find.byType(Scrollable).first);
    await t.tap(find.text('Delete Account'));
    await settle(t);
    final picture = t.widget<UserAvatar>(find.descendant(
        of: find.byType(BookclubLeavePopup), matching: find.byType(UserAvatar)));
    expect(picture.avatarUrl, 'pfp2');
    await shot(t, 'delete');
    await close(t);
  });

  testWidgets('a read book says which bookclub it was read with', (t) async {
    await open(t, const PublicProfilePage(userId: layla), width: 320);
    await tab(t, Icons.groups_rounded); // fits a narrow phone
    await tab(t, Icons.menu_book_rounded);
    await t.tap(find.byType(BookCoverTile).first);
    await settle(t);
    expect(find.text('Read with Lovely books'), findsOneWidget);
    await shot(t, 'sheet');
    await close(t);
  });

  test('a saved copy and an answer without the new columns still open', () {
    final old = ProfileClub.fromMap({'id': '1', 'name': 'A', 'image_url': null});
    expect(old.bookTitle, null);
    final full = ProfileClub.fromMap(club('B', book: 'Misery'));
    expect(ProfileClub.fromMap(full.toMap()).toMap(), full.toMap());
  });
}
