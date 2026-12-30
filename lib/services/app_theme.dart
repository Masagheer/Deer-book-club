import 'dart:async';

import 'package:deer_bookclub_app/widgets/theme/app_colors.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Light mode, dark mode, or whatever the phone uses.
///
/// The choice is read before the first page is drawn (see main), so a page is
/// never drawn in the wrong colours first.
class AppTheme {
  static const _key = 'app_theme_mode';
  static const _channel = MethodChannel('deer_bookclub_app/theme');

  static final mode = ValueNotifier<ThemeMode>(ThemeMode.system);
  static SharedPreferences? prefs;

  static Future<void> load() async {
    try {
      final p = prefs = await SharedPreferences.getInstance();
      final name = p.getString(_key);
      mode.value = ThemeMode.values.firstWhere(
        (m) => m.name == name,
        orElse: () => ThemeMode.system,
      );
    } catch (e) {
      debugPrint('THEME LOAD ERROR: $e');
    }
  }

  static void set(ThemeMode value) {
    mode.value = value; // the whole app changes now, saving can take its time
    unawaited(_save(value));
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

  static final light = ThemeData(
    colorScheme: ColorScheme.fromSeed(seedColor: const Color(0xFFE74265)),
    scaffoldBackgroundColor: AppColors.light.page,
    bottomSheetTheme:
        BottomSheetThemeData(backgroundColor: AppColors.light.sheet),
  );

  /// Widgets that pick their own colours (dialogs, menus, switches, spinners)
  /// take them from here.
  static final dark = _dark(AppColors.dark);

  static final _picked = WidgetStateProperty.resolveWith((states) =>
      states.contains(WidgetState.selected) ? const Color(0xFFE74265) : null);

  static ThemeData _dark(AppColors c) {
    final scheme = ColorScheme.fromSeed(
      seedColor: const Color(0xFFE74265),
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
      colorScheme: scheme,
      scaffoldBackgroundColor: c.page,
      canvasColor: c.page,
      dividerColor: c.divider,
      bottomSheetTheme: BottomSheetThemeData(backgroundColor: c.sheet),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          backgroundColor: const Color(0xFFE74265),
          foregroundColor: Colors.white,
        ),
      ),
      // white numbers need the deeper pink behind them
      datePickerTheme: DatePickerThemeData(
        dayBackgroundColor: _picked,
        todayBackgroundColor: _picked,
        yearBackgroundColor: _picked,
      ),
      snackBarTheme: SnackBarThemeData(
        backgroundColor: c.track,
        contentTextStyle: GoogleFonts.figtree(fontSize: 14, color: c.text),
        actionTextColor: c.accent,
      ),
    );
  }
}
