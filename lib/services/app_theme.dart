import 'dart:async';

import 'package:deer_bookclub_app/widgets/theme/app_colors.dart';
import 'package:deer_bookclub_app/widgets/theme/theme_color.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Light mode, dark mode, or whatever the phone uses, and the app's colour.
///
/// Both choices are read before the first page is drawn (see main), so a page is
/// never drawn in the wrong colours first.
class AppTheme {
  static const _key = 'app_theme_mode';
  static const _colorKey = 'app_theme_color';
  static const _channel = MethodChannel('deer_bookclub_app/theme');

  static final mode = ValueNotifier<ThemeMode>(ThemeMode.system);
  static final color = ValueNotifier<ThemeColor>(ThemeColor.pink);
  static SharedPreferences? prefs;

  static Future<void> load() async {
    try {
      final p = prefs = await SharedPreferences.getInstance();
      final name = p.getString(_key);
      mode.value = ThemeMode.values.firstWhere(
        (m) => m.name == name,
        orElse: () => ThemeMode.system,
      );
      final colorName = p.getString(_colorKey);
      color.value = ThemeColor.values.firstWhere(
        (c) => c.name == colorName,
        orElse: () => ThemeColor.pink,
      );
    } catch (e) {
      debugPrint('THEME LOAD ERROR: $e');
    }
  }

  static void set(ThemeMode value) {
    mode.value = value; // the whole app changes now, saving can take its time
    unawaited(_save(value));
  }

  static void setColor(ThemeColor value) {
    color.value = value;
    unawaited(_saveColor(value));
  }

  static Future<void> _saveColor(ThemeColor value) async {
    try {
      final p = prefs ??= await SharedPreferences.getInstance();
      await p.setString(_colorKey, value.name);
    } catch (e) {
      debugPrint('THEME COLOR SAVE ERROR: $e');
    }
  }

  static Future<void> _save(ThemeMode value) async {
    try {
      final p = prefs ??= await SharedPreferences.getInstance();
      await p.setString(_key, value.name);
      // Android 12 and up: the launch screen follows this choice too
      await _channel.invokeMethod<void>('setMode', value.name);
    } on MissingPluginException {
      // iPhone, and tests
    } catch (e) {
      debugPrint('THEME SAVE ERROR: $e');
    }
  }

  /// For the few places that have no BuildContext yet, like initState.
  static bool get isDark => switch (mode.value) {
        ThemeMode.dark => true,
        ThemeMode.light => false,
        ThemeMode.system =>
          WidgetsBinding.instance.platformDispatcher.platformBrightness ==
              Brightness.dark,
      };

  static String label(ThemeMode m) => switch (m) {
        ThemeMode.light => 'Light',
        ThemeMode.dark => 'Dark',
        ThemeMode.system => 'Same as phone',
      };

  static final _themes = <AppColors, ThemeData>{};

  /// The app's two looks, in the colour the reader chose.
  static ThemeData get light {
    final c = AppColors.of(color.value, dark: false);
    return _themes[c] ??= _light(c);
  }

  static ThemeData get dark {
    final c = AppColors.of(color.value, dark: true);
    return _themes[c] ??= _dark(c);
  }

  static ThemeData _light(AppColors c) => ThemeData(
        extensions: [c],
        colorScheme: ColorScheme.fromSeed(seedColor: c.brand),
        scaffoldBackgroundColor: c.page,
        bottomSheetTheme: BottomSheetThemeData(backgroundColor: c.sheet),
      );

  /// Widgets that pick their own colours (dialogs, menus, switches, spinners)
  /// take them from here.
  static ThemeData _dark(AppColors c) {
    final picked = WidgetStateProperty.resolveWith((states) =>
        states.contains(WidgetState.selected) ? c.brand : null);
    final scheme = ColorScheme.fromSeed(
      seedColor: c.brand,
      brightness: Brightness.dark,
    ).copyWith(
      primary: c.accent,
      onPrimary: Colors.white,
      error: c.error,
      surface: c.page,
      onSurface: c.text,
      onSurfaceVariant: c.textSoft,
      surfaceDim: c.page,
      surfaceBright: c.softFill,
      surfaceContainerLowest: c.page,
      surfaceContainerLow: c.sheet,
      surfaceContainer: c.sheet,
      surfaceContainerHigh: c.sheet,
      surfaceContainerHighest: c.softFill,
      surfaceTint: Colors.transparent,
      outline: c.fieldBorder,
      outlineVariant: c.divider,
    );
    return ThemeData(
      extensions: [c],
      colorScheme: scheme,
      scaffoldBackgroundColor: c.page,
      canvasColor: c.page,
      dividerColor: c.divider,
      bottomSheetTheme: BottomSheetThemeData(backgroundColor: c.sheet),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          backgroundColor: c.brand,
          foregroundColor: Colors.white,
        ),
      ),
      // white numbers need the deeper colour behind them
      datePickerTheme: DatePickerThemeData(
        dayBackgroundColor: picked,
        todayBackgroundColor: picked,
        yearBackgroundColor: picked,
      ),
      snackBarTheme: SnackBarThemeData(
        backgroundColor: c.track,
        contentTextStyle: GoogleFonts.figtree(fontSize: 14, color: c.text),
        actionTextColor: c.accent,
      ),
    );
  }
}
