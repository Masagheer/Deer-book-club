import 'dart:io';

import 'package:deer_bookclub_app/screens/Account/theme_color_page.dart';
import 'package:deer_bookclub_app/widgets/buttons/gradient_button.dart';
import 'package:deer_bookclub_app/widgets/settings/color_wheel.dart';
import 'package:deer_bookclub_app/screens/epub/reader/models/reader_settings.dart';
import 'package:deer_bookclub_app/services/app_theme.dart';
import 'package:deer_bookclub_app/widgets/theme/app_colors.dart';
import 'package:deer_bookclub_app/widgets/theme/theme_color.dart';
import 'package:deer_bookclub_app/widgets/theme/theme_snap.dart';
import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:shared_preferences/shared_preferences.dart';

double _ratio(Color a, Color b) {
  final x = a.computeLuminance() + .05, y = b.computeLuminance() + .05;
  return x > y ? x / y : y / x;
}

/// What the app puts on top of what, and how well it can be read.
Map<String, double> _readable(AppColors c) => {
      'white on a button': _ratio(Colors.white, c.brand),
      'icon on the page': _ratio(c.brand, c.page),
      'icon on a card': _ratio(c.brand, c.card),
      'icon on a pale box': _ratio(c.brand, c.pinkTint),
      'link on the page': _ratio(c.accent, c.page),
      'link on a card': _ratio(c.accent, c.card),
      'link on a pale box': _ratio(c.accent, c.pinkTint),
      'strong link on a pale box': _ratio(c.accentDeep, c.blush),
      'text on a pale box': _ratio(c.text, c.pinkTint),
      'description on a pale box': _ratio(c.textSoft, c.pinkTint),
      'text on a stronger box': _ratio(c.text, c.blush),
      'year-end text': _ratio(c.inkSoft, c.blushSoft),
    };

/// Colours from the wheel that only just pass, all around it.
final _edges = [
  for (var hue = 0.0; hue < 360; hue += 30)
    for (final saturation in [0.2, 0.6, 1.0])
      for (final value in [0.05, 1.0]) // too dark and too light
        ThemeColor.own(ThemeColor.closest(
            HSVColor.fromAHSV(1, hue, saturation, value).toColor())),
];

Widget _app(Widget home) => ListenableBuilder(
      listenable: Listenable.merge([AppTheme.mode, AppTheme.color]),
      builder: (_, __) => MaterialApp(
        theme: AppTheme.light,
        darkTheme: AppTheme.dark,
        themeMode: AppTheme.mode.value,
        themeAnimationStyle: AnimationStyle.noAnimation,
        builder: (_, child) => ThemeSnap(child: child!),
        home: home,
      ),
    );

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
    AppTheme.mode.value = ThemeMode.light;
    AppTheme.color.value = ThemeColor.pink;
  });

  for (final dark in [false, true]) {
    test('no color is harder to read than pink, ${dark ? 'dark' : 'light'}',
        () {
      final pink = _readable(AppColors.of(ThemeColor.pink, dark: dark));
      for (final color in [...ThemeColor.values, ..._edges]) {
        final c = AppColors.of(color, dark: dark);
        _readable(c).forEach((what, ratio) {
          // 3% less can't be seen, and shades can't be matched exactly
          expect(ratio, greaterThan(pink[what]! * 0.97),
              reason: '${color.label} ${color.color}: $what');
        });
      }
    });
  }

  test('the reader keeps the color visible on every page color', () {
    for (final color in [...ThemeColor.values, ..._edges]) {
      for (final theme in ReaderTheme.values) {
        for (final night in [false, true]) {
          final page = ReaderSettings(theme: theme, nightLight: night)
              .palette
              .background;
          double on(ThemeColor c) => _ratio(
              AppColors.of(c, dark: page.computeLuminance() < 0.2).brand, page);
          expect(on(color), greaterThan(on(ThemeColor.pink) * 0.97),
              reason: '${color.label} ${color.color} on ${theme.name}');
        }
      }
    }
  });

  test('pink is exactly as it was', () {
    expect(AppColors.of(ThemeColor.pink, dark: false),
        same(AppColors.light));
    expect(AppColors.of(ThemeColor.pink, dark: true), same(AppColors.dark));
    const shade = Color(0xFFF4A3B3);
    expect(AppColors.light.tone(shade), shade);
  });

  testWidgets('a tap changes the app at once, icons too, and is kept',
      (t) async {
    t.view.physicalSize = const Size(780, 1800);
    t.view.devicePixelRatio = 2;
    addTearDown(t.view.reset);
    await t.pumpWidget(_app(const ThemeColorPage()));
    await t.pump(const Duration(milliseconds: 200)); // the page's entrance
    await t.pumpAndSettle();

    final sky = ThemeColor.values.firstWhere((c) => c.id == 'sky');
    await t.tap(find.text('Sky blue'));
    await t.pump();

    final page = t.element(find.text('Done'));
    expect(page.colors.brand, sky.color);
    expect(DefaultSvgTheme.of(page)!.theme.currentColor, sky.color);

    await t.runAsync(() => Future<void>.delayed(Duration.zero));
    AppTheme.color.value = ThemeColor.pink;
    AppTheme.prefs = null;
    await t.runAsync(AppTheme.load);
    expect(AppTheme.color.value, sky);
  });

  test('the wheel says no to pale, very dark and gray colors', () {
    for (final c in ThemeColor.values) {
      expect(ThemeColor.check(c.color), ColorCheck.good, reason: c.label);
    }
    ColorCheck check(int c) => ThemeColor.check(Color(c));
    expect(check(0xFFFFC0CB), ColorCheck.tooLight); // pale pink
    expect(check(0xFFFFFF00), ColorCheck.tooLight); // yellow
    expect(check(0xFFFFFFFF), ColorCheck.tooLight);
    expect(check(0xFF3A0D22), ColorCheck.tooDark);
    expect(check(0xFF000000), ColorCheck.tooDark);
    expect(check(0xFF757575), ColorCheck.tooGray);
    for (final c in _edges) {
      expect(ThemeColor.check(c.color), ColorCheck.good, reason: '${c.color}');
    }
    for (final c in [0xFF000000, 0xFFFFFFFF, 0xFF757575, 0xFF0000FF]) {
      expect(ThemeColor.check(ThemeColor.closest(Color(c))), ColorCheck.good);
    }
  });

  testWidgets('a color from the wheel: refused, fixed, used and kept',
      (t) async {
    t.view.physicalSize = const Size(780, 2000);
    t.view.devicePixelRatio = 2;
    addTearDown(t.view.reset);
    await t.pumpWidget(_app(const ThemeColorPage()));
    await t.pump(const Duration(milliseconds: 200));
    await t.pumpAndSettle();
    await t.tap(find.text('Your own'));
    await t.pumpAndSettle();
    await t.pump(const Duration(milliseconds: 200));
    await t.pumpAndSettle();
    expect(find.text('This color works'), findsOneWidget); // it starts on pink

    // near the middle everything is pale
    final middle = t.getCenter(find.byType(ColorWheel));
    await t.dragFrom(middle + const Offset(-80, 0), const Offset(60, 0));
    await t.pumpAndSettle();
    expect(find.text('Too light'), findsOneWidget);
    final use = find.widgetWithText(GradientButton, 'Use this color');
    expect(t.widget<GradientButton>(use).enabled, isFalse);
    expect(AppTheme.color.value, ThemeColor.pink); // still only trying

    await t.tap(find.text('Fix it'));
    await t.pumpAndSettle();
    expect(find.text('This color works'), findsOneWidget);
    await t.tap(use);
    await t.pumpAndSettle();

    final mine = AppTheme.color.value;
    expect(mine.isOwn, isTrue);
    expect(find.text('Your own'), findsOneWidget);
    await t.runAsync(() => Future<void>.delayed(Duration.zero));
    AppTheme.color.value = ThemeColor.pink;
    AppTheme.prefs = null;
    await t.runAsync(AppTheme.load);
    expect(AppTheme.color.value, mine);
  });

  testWidgets('a color this version does not know opens as pink', (t) async {
    SharedPreferences.setMockInitialValues({'app_theme_color': 'gone'});
    await t.runAsync(AppTheme.load);
    expect(AppTheme.color.value, ThemeColor.pink);
  });

  test('no screen uses a pink that cannot change', () {
    // pictures and pages with their own art keep their colors
    const own = [
      'lib/services/social_links.dart',
      'lib/screens/year_end/recap/',
      'lib/widgets/year_end/confetti.dart',
      'lib/widgets/streak/animated_flame.dart',
      'lib/widgets/theme/',
    ];
    final pink = RegExp(
        r'0xFF(E74265|E83E63|E54368|EC3E60|E94F73|E64673)|\bkBrandPink\b',
        caseSensitive: false);
    final found = <String>[];
    for (final f in Directory('lib').listSync(recursive: true)) {
      final path = f.path.replaceAll(r'\', '/');
      if (f is! File || !path.endsWith('.dart')) continue;
      if (own.any(path.startsWith)) continue;
      final lines = f.readAsLinesSync();
      for (var i = 0; i < lines.length; i++) {
        if (lines[i].trimLeft().startsWith('//')) continue;
        if (pink.hasMatch(lines[i])) found.add('$path:${i + 1}');
      }
    }
    expect(found, isEmpty,
        reason: 'use context.colors.brand, accent or tone(...) instead');
  });
}
