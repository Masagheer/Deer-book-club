import 'package:flutter/material.dart';

/// The colours a reader can choose for the app. Hot pink is the app's own.
///
/// These are ready-made on purpose, there is no free colour picker: every one
/// is dark enough for white text on top of it and strong enough on a white
/// page. AppColors makes all the lighter and darker shades from it, each as
/// bright as the pink one it replaces, so nothing gets harder to read.
/// test/theme_color_test.dart checks that for every colour in this list.
enum ThemeColor {
  pink('Hot pink', Color(0xFFE74265)),
  orange('Burnt orange', Color(0xFFB4501A)),
  brown('Deer brown', Color(0xFF8A5A3C)),
  green('Forest green', Color(0xFF33753D)),
  teal('Teal', Color(0xFF117570)),
  blue('Ocean blue', Color(0xFF2C62C6)),
  purple('Purple', Color(0xFF7650C8)),
  plum('Plum', Color(0xFF9A3A86));

  final String label;
  final Color color;
  const ThemeColor(this.label, this.color);

  static final _pink = HSLColor.fromColor(pink.color);
  static final _pinkLight = pink.color.computeLuminance();

  /// In dark mode the main colour is as bright as the pink, so it still stands
  /// out on a dark card and white is still readable on it.
  double _strength(bool dark) =>
      dark ? 0.985 : color.computeLuminance() / _pinkLight;

  /// [shade] is one of the app's pinks; this is the same shade of this colour.
  Color tone(Color shade, {required bool dark}) =>
      this == pink ? shade : _tones[(this, dark, shade)] ??= _tone(shade, dark);

  static final _tones = <(ThemeColor, bool, Color), Color>{};

  Color _tone(Color shade, bool dark) {
    if (!dark && shade == pink.color) return color;
    final me = HSLColor.fromColor(color);
    final its = HSLColor.fromColor(shade);
    final bright = shade.computeLuminance();
    // strong pinks get this colour's own strength, pale ones stay as pale
    final target = bright < 0.25 && !(dark && bright < 0.15)
        ? bright * _strength(dark)
        : bright;
    final base = me
        .withSaturation(
            (its.saturation * me.saturation / _pink.saturation).clamp(0.0, 1.0))
        .withAlpha(1);
    // pale shades are the colour mixed with white, stronger ones are the same
    // hue made lighter or darker
    final pale = bright > 0.38;
    Color at(double x) => pale
        ? Color.lerp(color, Colors.white, x)!
        : base.withLightness(x).toColor();
    var low = 0.0, high = 1.0;
    for (var i = 0; i < 20; i++) {
      final mid = (low + high) / 2;
      if (at(mid).computeLuminance() < target) {
        low = mid;
      } else {
        high = mid;
      }
    }
    return at(low).withValues(alpha: shade.a);
  }
}
