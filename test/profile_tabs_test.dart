import 'dart:io';
import 'dart:ui' show instantiateImageCodec;

import 'package:deer_bookclub_app/models/profile_models.dart';
import 'package:deer_bookclub_app/screens/Account/account.dart';
import 'package:deer_bookclub_app/screens/public_profile_page.dart';
import 'package:deer_bookclub_app/services/app_theme.dart';
import 'package:deer_bookclub_app/services/image_cache.dart';
import 'package:deer_bookclub_app/widgets/profile/profile_tiles.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';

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

Map<String, dynamic> club(
  String name,
  int members, {
  String role = 'member',
  String? picture,
  String? book,
  String? cover,
  double? progress,
  bool finished = false,
}) => {
  'id': name,
  'name': name,
  'image_url': picture == null ? null : pic(picture),
  'member_count': members,
  'role': role,
  'book_title': book,
  'book_cover_url': cover == null ? null : pic(cover),
  'book_progress': progress,
  'book_finished': finished,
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
        club('Lovely books', 12, role: 'owner', picture: 'bookcover7.png',
            book: 'The Likeness', cover: 'bookcover5.png', progress: .42),
        club('Axe and love', 1,
            book: 'You Like It Darker', cover: 'bookcover6.png', progress: 0),
        club('Moonlit Readers of the Old Harbour Library', 128, role: 'admin',
            picture: 'bookcover3.png', book: 'Misery', progress: 1, finished: true),
        club('Slow Sundays', 4, book: 'Carrie'), // stopped reading it
        club('Quiet corner', 2),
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

  Future<void> shot(WidgetTester t, String name) async {
    if (shots == null) return;
    await expectLater(
        find.byType(MaterialApp), matchesGoldenFile('$shots/$name.png'));
  }

  testWidgets('bookclubs are cards with the book each one reads', (t) async {
    for (final dark in [false, true]) {
      final mode = dark ? 'dark' : 'light';
      await open(t, const AccountDetailsPage(), dark: dark);
      await shot(t, 'read-$mode');
      await tab(t, Icons.groups_rounded);
      expect(find.text('Owner · 12 members'), findsOneWidget);
      expect(find.text('1 member'), findsOneWidget);
      expect(find.text('42%'), findsOneWidget);
      expect(find.text('You haven\'t started yet'), findsOneWidget);
      await shot(t, 'clubs-$mode');
      await t.drag(find.text('Lovely books'), const Offset(0, -700));
      await settle(t);
      expect(find.text('You finished it'), findsOneWidget);
      expect(find.text('You stopped reading it'), findsOneWidget);
      await shot(t, 'clubs-down-$mode');
      await tab(t, Icons.auto_stories_rounded);
      await shot(t, 'reading-$mode');
      await t.pumpWidget(const SizedBox());
      await t.pump(const Duration(minutes: 1));
    }
  });

  testWidgets('a read book says which bookclub it was read with', (t) async {
    await open(t, const PublicProfilePage(userId: layla), width: 320);
    await tab(t, Icons.groups_rounded); // fits a narrow phone
    expect(find.text('Not started yet'), findsOneWidget);
    await tab(t, Icons.menu_book_rounded);
    await t.tap(find.byType(BookCoverTile).first);
    await settle(t);
    expect(find.text('Read with Lovely books'), findsOneWidget);
    await shot(t, 'sheet');
    await t.pumpWidget(const SizedBox());
    await t.pump(const Duration(minutes: 1));
  });

  test('a saved copy and an answer without the new columns still open', () {
    final old = ProfileClub.fromMap({'id': '1', 'name': 'A', 'image_url': null});
    expect((old.members, old.bookTitle, old.bookFinished), (null, null, false));
    final full = ProfileClub.fromMap(
        club('B', 3, book: 'Misery', progress: .5, role: 'owner'));
    expect(ProfileClub.fromMap(full.toMap()).toMap(), full.toMap());
  });
}
