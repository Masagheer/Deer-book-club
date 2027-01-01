import 'dart:io';

import 'package:deer_bookclub_app/main.dart';
import 'package:deer_bookclub_app/screens/Account/appearance_page.dart';
import 'package:deer_bookclub_app/screens/epub/reader/models/reader_settings.dart';
import 'package:deer_bookclub_app/services/app_theme.dart';
import 'package:deer_bookclub_app/widgets/empty_state.dart';
import 'package:deer_bookclub_app/widgets/profile/profile_parts.dart';
import 'package:deer_bookclub_app/widgets/theme/app_colors.dart';
import 'package:deer_bookclub_app/widgets/theme/theme_snap.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// A page that fades its own box, like many cards in the app do.
class _Page extends StatelessWidget {
  const _Page();

  @override
  Widget build(BuildContext context) => Scaffold(
        body: AnimatedContainer(
          key: const Key('box'),
          duration: const Duration(milliseconds: 300),
          color: context.colors.card,
          child: TextButton(
            onPressed: () => Navigator.push(context,
                MaterialPageRoute(builder: (_) => const AppearancePage())),
            child: const Text('Settings'),
          ),
        ),
      );
}

Widget _app(Widget home) => ValueListenableBuilder<ThemeMode>(
      valueListenable: AppTheme.mode,
      builder: (_, mode, __) => MaterialApp(
        theme: AppTheme.light,
        darkTheme: AppTheme.dark,
        themeMode: mode,
        themeAnimationStyle: AnimationStyle.noAnimation,
        builder: (_, child) => ThemeSnap(child: child!),
        home: home,
      ),
    );

Color? _boxColor(WidgetTester t) {
  final box = find.descendant(
      of: find.byKey(const Key('box'), skipOffstage: false),
      matching: find.byType(DecoratedBox, skipOffstage: false),
      skipOffstage: false);
  return (t.widget<DecoratedBox>(box.first).decoration as BoxDecoration).color;
}

void main() {
  setUpAll(() async {
    TestWidgetsFlutterBinding.ensureInitialized();
    GoogleFonts.breeSerif();
    for (final w in [400, 500, 600, 700, 800]) {
      GoogleFonts.figtree(fontWeight: FontWeight(w));
    }
    await GoogleFonts.pendingFonts();
  });

  setUp(() {
    SharedPreferences.setMockInitialValues({});
    AppTheme.prefs = null;
    AppTheme.mode.value = ThemeMode.system;
  });

  testWidgets('the saved choice is used from the first frame', (t) async {
    SharedPreferences.setMockInitialValues({'app_theme_mode': 'dark'});
    await t.runAsync(AppTheme.load);
    expect(AppTheme.mode.value, ThemeMode.dark);
    expect(AppTheme.isDark, isTrue);

    await t.pumpWidget(const MyApp()); // one frame, on a phone in light mode
    final context = t.element(find.byType(Scaffold).first);
    expect(Theme.of(context).scaffoldBackgroundColor, const Color(0xFF272727));
    await t.pumpWidget(const SizedBox());
    await t.pump(const Duration(seconds: 5));
  });

  testWidgets('follows the phone until something else is picked', (t) async {
    addTearDown(t.platformDispatcher.clearPlatformBrightnessTestValue);
    await t.pumpWidget(_app(const _Page()));
    expect(_boxColor(t), AppColors.light.card);

    t.platformDispatcher.platformBrightnessTestValue = Brightness.dark;
    await t.pump();
    await t.pump();
    expect(_boxColor(t), AppColors.dark.card);

    AppTheme.set(ThemeMode.light);
    await t.pump();
    await t.pump();
    expect(_boxColor(t), AppColors.light.card);
    expect(AppTheme.isDark, isFalse);
  });

  testWidgets('a tap changes every open page at once, and is kept', (t) async {
    await t.pumpWidget(_app(const _Page()));
    await t.tap(find.text('Settings'));
    await t.pumpAndSettle();

    await t.tap(find.text('Dark'));
    await t.pump(); // the change
    await t.pump(); // one frame later nothing is still fading

    final page = t.element(find.byType(AppearancePage));
    expect(Theme.of(page).brightness, Brightness.dark);
    // the page underneath, which nobody sees yet, is already dark too
    expect(_boxColor(t), AppColors.dark.card);

    // so on the way back no old colour shows
    await t.tap(find.text('Done'));
    for (var i = 0; i < 30; i++) {
      await t.pump(const Duration(milliseconds: 16));
      expect(_boxColor(t), AppColors.dark.card);
    }
    await t.pumpAndSettle();

    await t.runAsync(() => Future<void>.delayed(Duration.zero));
    final prefs = await SharedPreferences.getInstance();
    expect(prefs.getString('app_theme_mode'), 'dark');
  });

  testWidgets('a pinned tab row changes too, without scrolling', (t) async {
    final tabs = TabController(length: 2, vsync: t);
    addTearDown(tabs.dispose);
    const items = [
      (icon: Icons.menu_book, size: 24.0, name: 'Books'),
      (icon: Icons.groups, size: 24.0, name: 'Bookclubs'),
    ];
    // the page around the row uses the colors too, as the real pages do
    await t.pumpWidget(_app(Builder(
      builder: (context) => Scaffold(
        backgroundColor: context.colors.page,
        body: CustomScrollView(slivers: [
          SliverPersistentHeader(
              pinned: true, delegate: ProfileTabsDelegate(tabs, items)),
        ]),
      ),
    )));
    expect(t.widget<TabBar>(find.byType(TabBar)).labelColor,
        AppColors.light.text);

    AppTheme.set(ThemeMode.dark);
    await t.pump();
    expect(
        t.widget<TabBar>(find.byType(TabBar)).labelColor, AppColors.dark.text);
  });

  testWidgets('an empty page shows the dark picture in dark mode', (t) async {
    const light = 'assets/empty_states/No_books_empty_crop.png';
    String shown() => (t.widget<Image>(find.byType(Image)).image as AssetImage)
        .assetName;

    await t.pumpWidget(_app(const Scaffold(
        body: EmptyState(message: 'No Books Found', imageURL: light))));
    expect(shown(), light);

    AppTheme.set(ThemeMode.dark);
    await t.pump();
    expect(shown(), 'assets/empty_states/No_books_empty_crop_dark.png');
  });

  test('every empty page picture has a dark one', () {
    final used = <String>{
      for (final f in Directory('lib').listSync(recursive: true))
        if (f is File && f.path.endsWith('.dart'))
          for (final m in RegExp(r'assets/empty_states/\w+\.png')
              .allMatches(f.readAsStringSync()))
            m[0]!
    };
    expect(used, isNotEmpty);
    for (final path in used) {
      final dark = EmptyState.darkVersion(path);
      expect(File(dark).existsSync(), isTrue, reason: 'missing $dark');
    }
  });

  testWidgets('a book opens dark in dark mode, and each mode keeps its own page',
      (t) async {
    SharedPreferences.setMockInitialValues(
        {'reader_theme': ReaderTheme.sepia.index});
    final prefs = await SharedPreferences.getInstance();
    expect(ReaderSettings.read(prefs, dark: false).theme, ReaderTheme.sepia);
    expect(ReaderSettings.read(prefs, dark: true).theme, ReaderTheme.dark);

    final picked = ReaderSettings.read(prefs, dark: true)
        .copyWith(theme: ReaderTheme.light);
    await picked.save(dark: true);
    expect(ReaderSettings.read(prefs, dark: true).theme, ReaderTheme.light);
    expect(ReaderSettings.read(prefs, dark: false).theme, ReaderTheme.sepia);
  });

  // 4.5 is the usual limit for normal text, 3 for large text and icons
  test('dark colors are easy to read', () {
    double ratio(Color a, Color b) {
      final x = a.computeLuminance() + .05, y = b.computeLuminance() + .05;
      return x > y ? x / y : y / x;
    }

    const c = AppColors.dark;
    for (final back in [c.page, c.sheet, c.card, c.softFill, c.paleFill]) {
      for (final text in [c.text, c.textSoft, c.error]) {
        expect(ratio(text, back), greaterThan(4.5), reason: '$text on $back');
      }
    }
    for (final back in [c.page, c.sheet, c.card]) {
      for (final text in [c.textHint, c.textFaint, c.accent, c.accentDeep]) {
        expect(ratio(text, back), greaterThan(4.5), reason: '$text on $back');
      }
    }
  });
}
