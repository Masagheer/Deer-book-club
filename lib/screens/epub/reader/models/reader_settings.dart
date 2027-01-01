import 'package:deer_bookclub_app/widgets/theme/app_colors.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../reader_config.dart';

enum ReaderTheme { light, sepia, dark }

enum ReaderAlign { justify, left }

/// How comments show while reading: a line and a bubble by the text, only a
/// count at the bottom of the page, or nothing.
enum CommentView { show, hint, hide }

class ReaderFont {
  final String label;
  final String family; // Google Fonts name
  const ReaderFont(this.label, this.family);
}

class ReaderPalette {
  final Color background;
  final Color bar;
  final Color text;
  final Color muted;
  final Color track; // outlines and inactive slider tracks
  const ReaderPalette({
    required this.background,
    required this.bar,
    required this.text,
    required this.muted,
    required this.track,
  });

  /// The app's colour, in the strength that stands out on this page. The page
  /// can be dark while the app is light, so this can't use context.colors.
  Color accent(BuildContext context) => AppColors.of(
        context.colors.themeColor,
        dark: background.computeLuminance() < 0.2,
      ).brand;
}

class ReaderSettings {
  static const List<ReaderFont> fonts = [
    ReaderFont('Original', 'Bree Serif'),
    ReaderFont('Literata', 'Literata'),
    ReaderFont('Merriweather', 'Merriweather'),
    ReaderFont('Lora', 'Lora'),
    ReaderFont('Sans', 'Figtree'),
  ];

  final int fontIndex;
  final int fontPercent; // 70..180
  final int linePercent; // 80..150
  final ReaderAlign align;
  final ReaderTheme theme;
  final double brightness; // 0.3..1.0
  final bool nightLight;
  final CommentView comments;

  const ReaderSettings({
    this.fontIndex = 0,
    this.fontPercent = 100,
    this.linePercent = 100,
    this.align = ReaderAlign.justify,
    this.theme = ReaderTheme.light,
    this.brightness = 1.0,
    this.nightLight = false,
    this.comments = CommentView.show,
  });

  ReaderSettings copyWith({
    int? fontIndex,
    int? fontPercent,
    int? linePercent,
    ReaderAlign? align,
    ReaderTheme? theme,
    double? brightness,
    bool? nightLight,
    CommentView? comments,
  }) {
    return ReaderSettings(
      fontIndex: fontIndex ?? this.fontIndex,
      fontPercent: fontPercent ?? this.fontPercent,
      linePercent: linePercent ?? this.linePercent,
      align: align ?? this.align,
      theme: theme ?? this.theme,
      brightness: brightness ?? this.brightness,
      nightLight: nightLight ?? this.nightLight,
      comments: comments ?? this.comments,
    );
  }

  double get fontSize => ReaderConfig.baseFontSize * fontPercent / 100;
  double get lineHeight => ReaderConfig.baseLineHeight * linePercent / 100;

  /// True when pages would break the same way (so no re-measuring needed).
  bool sameLayoutAs(ReaderSettings o) =>
      fontIndex == o.fontIndex &&
      fontPercent == o.fontPercent &&
      linePercent == o.linePercent;

  TextStyle get bodyStyle => GoogleFonts.getFont(
        fonts[fontIndex].family,
        fontSize: fontSize,
        height: lineHeight,
        color: palette.text,
      );

  TextStyle get headingStyle => GoogleFonts.getFont(
        fonts[fontIndex].family,
        fontSize: fontSize + 5,
        height: 1.3,
        color: palette.text,
      );

  ReaderPalette get palette {
    switch (theme) {
      case ReaderTheme.light:
        return nightLight
            ? const ReaderPalette(
                background: Color(0xFFF6EBDC),
                bar: Color(0xFFF6EBDC),
                text: Color(0xFF3A2E24),
                muted: Color(0xFFA89580),
                track: Color(0xFFE2D3BE),
              )
            : const ReaderPalette(
                background: Color(0xFFFBF7F2),
                bar: Color(0xFFFBF7F2),
                text: Color(0xFF1F1F1F),
                muted: Color(0xFFA2A2A2),
                track: Color(0xFFE3DCD3),
              );
      case ReaderTheme.sepia:
        return nightLight
            ? const ReaderPalette(
                background: Color(0xFFEBD2A6),
                bar: Color(0xFFEBD2A6),
                text: Color(0xFF4A3220),
                muted: Color(0xFF9A8060),
                track: Color(0xFFD9BE8F),
              )
            : const ReaderPalette(
                background: Color(0xFFF1E3C6),
                bar: Color(0xFFF1E3C6),
                text: Color(0xFF5B4636),
                muted: Color(0xFF9A8468),
                track: Color(0xFFDFCDA6),
              );
      case ReaderTheme.dark:
        return nightLight
            ? const ReaderPalette(
                background: Color(0xFF000000),
                bar: Color(0xFF1A130C),
                text: Color(0xFFD9A066), // warm amber instead of white
                muted: Color(0xFF8C6A42),
                track: Color(0xFF3A2C1C),
              )
            : const ReaderPalette(
                background: Color(0xFF000000),
                bar: Color(0xFF161616),
                text: Color(0xFFE6E6E6),
                muted: Color(0xFF8A8A8A),
                track: Color(0xFF3A3A3A),
              );
    }
  }

  // ---- saving / loading ----

  // The page colour is remembered apart for the app's light and dark mode, so
  // a book opened in dark mode starts dark.
  static String _themeKey(bool dark) =>
      dark ? 'reader_theme_dark' : 'reader_theme';

  static Future<ReaderSettings> load({required bool dark}) async =>
      read(await SharedPreferences.getInstance(), dark: dark);

  static ReaderSettings read(SharedPreferences p, {required bool dark}) {
    final fallback = dark ? ReaderTheme.dark : ReaderTheme.light;
    return ReaderSettings(
      fontIndex: (p.getInt('reader_font') ?? 0).clamp(0, fonts.length - 1),
      fontPercent: (p.getInt('reader_font_pct') ?? 100).clamp(70, 180),
      linePercent: (p.getInt('reader_line_pct') ?? 100).clamp(80, 150),
      align: ReaderAlign
          .values[(p.getInt('reader_align') ?? 0).clamp(0, 1)],
      theme: ReaderTheme
          .values[(p.getInt(_themeKey(dark)) ?? fallback.index).clamp(0, 2)],
      brightness: (p.getDouble('reader_brightness') ?? 1.0).clamp(0.3, 1.0),
      nightLight: p.getBool('reader_night') ?? false,
      comments: CommentView
          .values[(p.getInt('reader_comments') ?? 0).clamp(0, 2)],
    );
  }

  Future<void> save({required bool dark}) async {
    final p = await SharedPreferences.getInstance();
    await p.setInt('reader_font', fontIndex);
    await p.setInt('reader_font_pct', fontPercent);
    await p.setInt('reader_line_pct', linePercent);
    await p.setInt('reader_align', align.index);
    await p.setInt(_themeKey(dark), theme.index);
    await p.setDouble('reader_brightness', brightness);
    await p.setBool('reader_night', nightLight);
    await p.setInt('reader_comments', comments.index);
  }
}