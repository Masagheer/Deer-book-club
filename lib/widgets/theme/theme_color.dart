import 'package:flutter/material.dart';

/// What the app says about a colour someone made on the colour wheel.
enum ColorCheck { good, tooLight, tooDark, tooGray }

/// The colour a reader chose for the app: a ready-made one from [values], or
/// their own from the colour wheel. Hot pink is the app's own.
///
/// AppColors makes all the lighter and darker shades from it, each as bright
/// as the pink one it replaces, so only the colour itself has to be checked:
/// see [check]. test/theme_color_test.dart checks every ready-made one.
@immutable
class ThemeColor {
  /// How the choice is saved; null for one from the colour wheel.
  final String? id;
  final String label;
  final Color color;
  const ThemeColor._(this.id, this.label, this.color);
  const ThemeColor.own(this.color)
      : id = null,
        label = 'Your own';

  static const pink = ThemeColor._('pink', 'Hot pink', Color(0xFFE74265));

  static const values = [
    pink,
    ThemeColor._('raspberry', 'Raspberry', Color(0xFFC2255C)),
    ThemeColor._('cherry', 'Cherry', Color(0xFFC22F45)),
    ThemeColor._('coral', 'Coral', Color(0xFFDB5141)),
    ThemeColor._('peony', 'Peony', Color(0xFFD93A94)),
    ThemeColor._('dustyRose', 'Dusty rose', Color(0xFFB8607A)),
    ThemeColor._('roseGold', 'Rose gold', Color(0xFFB5695A)),
    ThemeColor._('mauve', 'Mauve', Color(0xFF8F5C86)),
    ThemeColor._('orchid', 'Orchid', Color(0xFFB653C4)),
    ThemeColor._('lavender', 'Lavender', Color(0xFF8F6BD9)),
    ThemeColor._('berry', 'Berry', Color(0xFFA03A7A)),
    ThemeColor._('periwinkle', 'Periwinkle', Color(0xFF5E70DB)),
    ThemeColor._('sky', 'Sky blue', Color(0xFF2F7FC4)),
    ThemeColor._('lagoon', 'Lagoon', Color(0xFF17858A)),
    ThemeColor._('sage', 'Sage', Color(0xFF5C8060)),
  ];

  bool get isOwn => id == null;

  /// What is saved on the phone, and back.
  String get saved =>
      id ?? '#${color.toARGB32().toRadixString(16).padLeft(8, '0')}';

  static ThemeColor read(String? saved) {
    if (saved == null) return pink;
    if (saved.startsWith('#')) {
      final value = int.tryParse(saved.substring(1), radix: 16);
      if (value == null) return pink;
      final color = Color(value).withValues(alpha: 1);
      return check(color) == ColorCheck.good ? ThemeColor.own(color) : pink;
    }
    return values.firstWhere((c) => c.id == saved, orElse: () => pink);
  }

  @override
  bool operator ==(Object other) =>
      other is ThemeColor && other.id == id && other.color == color;

  @override
  int get hashCode => Object.hash(id, color);

  /// Whether the app can use [color]. White text goes on top of it, so it
  /// can't be lighter than the pink. A very dark one looks like plain text and
  /// gets lost on dark pages, and a gray one looks like a switched-off button.
  static ColorCheck check(Color color) {
    final hsv = HSVColor.fromColor(color);
    final light = color.computeLuminance();
    if (light > _pinkLight) return ColorCheck.tooLight;
    if (light < _darkest) return ColorCheck.tooDark;
    if (hsv.saturation < _grayest) return ColorCheck.tooGray;
    return ColorCheck.good;
  }

  static const _darkest = 0.09;
  static const _grayest = 0.15;

  /// The nearest colour to [color] that passes [check], in the same hue.
  static Color closest(Color color) {
    if (check(color) == ColorCheck.good) return color;
    var hsv = HSVColor.fromColor(color);
    if (hsv.saturation < _grayest + 0.03) {
      hsv = hsv.withSaturation(_grayest + 0.03);
    }
    double light() => hsv.toColor().computeLuminance();
    // lighter first by brightness, then (pure blue) by mixing in white
    while (light() < _darkest + 0.004) {
      hsv = hsv.value < 0.99
          ? hsv.withValue((hsv.value + 0.01).clamp(0.0, 1.0))
          : hsv.withSaturation(hsv.saturation - 0.01);
    }
    while (light() > _pinkLight - 0.004) {
      hsv = hsv.withValue(hsv.value - 0.01);
    }
    return hsv.toColor();
  }

  static final _pink = HSLColor.fromColor(pink.color);
  static final _pinkLight = pink.color.computeLuminance();

  /// In dark mode the main colour is as bright as the pink, so it still stands
  /// out on a dark card and white is still readable on it.
  double _strength(bool dark) =>
      dark ? 0.985 : color.computeLuminance() / _pinkLight;

  /// [shade] is one of the app's pinks; this is the same shade of this colour.
  Color tone(Color shade, {required bool dark}) =>
      this == pink ? shade : _remember(shade, dark);

  Color _remember(Color shade, bool dark) {
    // someone sliding over the colour wheel makes hundreds of these
    if (_tones.length > 2000) _tones.clear();
    return _tones[(this, dark, shade)] ??= _tone(shade, dark);
  }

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
