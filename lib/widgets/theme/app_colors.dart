import 'package:deer_bookclub_app/widgets/theme/brand_colors.dart';
import 'package:deer_bookclub_app/widgets/theme/theme_color.dart';
import 'package:flutter/material.dart';

/// Every colour that changes between light and dark mode, or with the colour
/// the reader chose for the app (ThemeColor). Read them in a
/// build method with `context.colors`, so a page always has the right colour
/// from its first frame and repaints when the mode changes:
///
///     color: context.colors.text
///
/// The app's pink is `context.colors.brand`, for buttons and anything filled
/// with it, and `context.colors.accent` for text. For any other pink, wrap it:
/// `context.colors.tone(const Color(0xFFF4A3B3))`. Never use a pink directly,
/// it would stay pink when the reader picks another colour.
@immutable
class AppColors extends ThemeExtension<AppColors> {
  final bool isDark;
  final ThemeColor themeColor;

  // surfaces, from the back to the front
  final Color page;
  final Color sheet; // bottom sheets, popups and dialogs
  final Color card; // cards, menus and round buttons on top of a page
  final Color field; // inside a text field or an empty checkbox
  final Color softFill; // grey buttons and chips
  final Color paleFill;
  final Color track; // the empty part of a progress bar

  // text and icons
  final Color text;
  final Color textSoft; // descriptions
  final Color textHint;
  final Color textFaint;
  final Color brand; // filled buttons, with white on top
  final Color accent; // pink text and icons
  final Color accentDeep;
  final Color error;
  final Color success;

  // lines
  final Color fieldBorder;
  final Color divider;
  final Color handle; // the small bar at the top of a sheet

  // tinted boxes
  final Color pinkTint;
  final Color pinkTintBorder;
  final Color successTint;

  // year-end pages and links
  final Color ink;
  final Color inkSoft;
  final Color inkLine;
  final Color cream;
  final Color blush;
  final Color blushSoft;

  const AppColors._({
    required this.isDark,
    this.themeColor = ThemeColor.pink,
    this.brand = kBrandPink,
    required this.page,
    required this.sheet,
    required this.card,
    required this.field,
    required this.softFill,
    required this.paleFill,
    required this.track,
    required this.text,
    required this.textSoft,
    required this.textHint,
    required this.textFaint,
    required this.accent,
    required this.accentDeep,
    required this.error,
    required this.success,
    required this.fieldBorder,
    required this.divider,
    required this.handle,
    required this.pinkTint,
    required this.pinkTintBorder,
    required this.successTint,
    required this.ink,
    required this.inkSoft,
    required this.inkLine,
    required this.cream,
    required this.blush,
    required this.blushSoft,
  });

  static const light = AppColors._(
    isDark: false,
    page: Colors.white,
    sheet: Colors.white,
    card: Colors.white,
    field: Colors.white,
    softFill: Color(0xFFEDF0F3),
    paleFill: Color(0xFFF7F8FA),
    track: Color(0xFFE2E2E2),
    text: Colors.black,
    textSoft: Color(0xFF6E6E6E),
    textHint: Color(0xFF8A8A8A),
    textFaint: Color(0xFFA2A2A2),
    accent: Color(0xFFE74265),
    accentDeep: Color(0xFFC52C4F),
    error: Color(0xFFE53935),
    success: Color(0xFF3C9A52),
    fieldBorder: Color(0xFFE6E6E6),
    divider: Color(0xFFE6E6E6),
    handle: Color(0xFFDADDE1),
    pinkTint: Color(0xFFFFF0F2),
    pinkTintBorder: Color(0xFFF8D6DC),
    successTint: Color(0xFFE3F3E7),
    ink: Color(0xFF2B1D22),
    inkSoft: Color(0xFF6F6166),
    inkLine: Color(0xFFCFC5C8),
    cream: Color(0xFFFFFAF6),
    blush: Color(0xFFFDD1D1),
    blushSoft: Color(0xFFFFF1F1),
  );

  static const dark = AppColors._(
    isDark: true,
    page: Color(0xFF272727),
    sheet: Color(0xFF2F2F2F),
    card: Color(0xFF363636),
    field: Colors.transparent,
    softFill: Color(0xFF404040),
    paleFill: Color(0xFF343434),
    track: Color(0xFF4A4A4A),
    text: Color(0xFFF5F5F5),
    textSoft: Color(0xFFBDBDBD),
    textHint: Color(0xFFABABAB),
    textFaint: Color(0xFFA2A2A2),
    accent: Color(0xFFF47A92),
    accentDeep: Color(0xFFF7909F),
    error: Color(0xFFFF8A84),
    success: Color(0xFF74CC8B),
    fieldBorder: Color(0xFF8E8E8E),
    divider: Color(0xFF454545),
    handle: Color(0xFF5C5C5C),
    pinkTint: Color(0xFF452C32),
    pinkTintBorder: Color(0xFF6B3D48),
    successTint: Color(0xFF263D2C),
    ink: Color(0xFFF5EEF0),
    inkSoft: Color(0xFFC0B4B8),
    inkLine: Color(0xFF6A5E62),
    cream: Color(0xFF343231),
    blush: Color(0xFF6A3B45),
    blushSoft: Color(0xFF3E2C30),
  );

  static final _made = <(ThemeColor, bool), AppColors>{
    (ThemeColor.pink, false): light,
    (ThemeColor.pink, true): dark,
  };

  /// The colours for one choice. Always the same object for the same choice.
  static AppColors of(ThemeColor color, {required bool dark}) =>
      _made[(color, dark)] ??= _make(color, dark ? AppColors.dark : light);

  /// The colours for one that is only being tried out, on the colour wheel.
  static AppColors trying(Color color, {required bool dark}) =>
      _make(ThemeColor.own(color), dark ? AppColors.dark : light);

  static AppColors _make(ThemeColor color, AppColors base) {
    Color t(Color pink) => color.tone(pink, dark: base.isDark);
    return AppColors._(
      themeColor: color,
      brand: t(kBrandPink),
      isDark: base.isDark,
      page: base.page,
      sheet: base.sheet,
      card: base.card,
      field: base.field,
      softFill: base.softFill,
      paleFill: base.paleFill,
      track: base.track,
      text: base.text,
      textSoft: base.textSoft,
      textHint: base.textHint,
      textFaint: base.textFaint,
      accent: t(base.accent),
      accentDeep: t(base.accentDeep),
      error: base.error,
      success: base.success,
      fieldBorder: base.fieldBorder,
      divider: base.divider,
      handle: base.handle,
      pinkTint: t(base.pinkTint),
      pinkTintBorder: t(base.pinkTintBorder),
      successTint: base.successTint,
      ink: base.ink,
      inkSoft: base.inkSoft,
      inkLine: base.inkLine,
      cream: base.cream,
      blush: t(base.blush),
      blushSoft: t(base.blushSoft),
    );
  }

  /// The same shade as this [pink], in the colour the reader chose.
  Color tone(Color pink) => themeColor.tone(pink, dark: isDark);

  @override
  AppColors copyWith() => this;

  @override
  AppColors lerp(AppColors? other, double t) =>
      other == null || t < 0.5 ? this : other;
}

extension AppColorsContext on BuildContext {
  AppColors get colors {
    final theme = Theme.of(this);
    return theme.extension<AppColors>() ??
        (theme.brightness == Brightness.dark ? AppColors.dark : AppColors.light);
  }

  /// For a colour that only one place uses.
  Color pick(Color light, Color dark) => colors.isDark ? dark : light;
}
