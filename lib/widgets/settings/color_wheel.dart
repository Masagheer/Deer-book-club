import 'dart:math' as math;

import 'package:deer_bookclub_app/widgets/theme/app_colors.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';

/// Once around the wheel, red to red.
const wheelColors = [
  Color(0xFFFF0000),
  Color(0xFFFFFF00),
  Color(0xFF00FF00),
  Color(0xFF00FFFF),
  Color(0xFF0000FF),
  Color(0xFFFF00FF),
  Color(0xFFFF0000),
];

/// A round colour picker: the kind of colour goes around it, and it gets paler
/// towards the middle. How dark it is comes from the slider below it.
class ColorWheel extends StatelessWidget {
  final HSVColor value;
  final ValueChanged<HSVColor> onChanged;
  final double size;
  const ColorWheel({
    super.key,
    required this.value,
    required this.onChanged,
    this.size = 240,
  });

  void _pick(Offset at) {
    final from = at - Offset(size / 2, size / 2);
    final hue = (from.direction * 180 / math.pi + 360) % 360;
    final saturation = (from.distance / (size / 2)).clamp(0.0, 1.0);
    onChanged(value.withHue(hue).withSaturation(saturation));
  }

  @override
  Widget build(BuildContext context) => Semantics(
        label: 'Color wheel',
        // takes the finger before the page can scroll away under it
        child: RawGestureDetector(
          gestures: {
            EagerGestureRecognizer:
                GestureRecognizerFactoryWithHandlers<EagerGestureRecognizer>(
              EagerGestureRecognizer.new,
              (_) {},
            ),
          },
          child: Listener(
            onPointerDown: (e) => _pick(e.localPosition),
            onPointerMove: (e) => _pick(e.localPosition),
            child: CustomPaint(
              size: Size.square(size),
              painter: _WheelPainter(value),
            ),
          ),
        ),
      );
}

class _WheelPainter extends CustomPainter {
  final HSVColor value;
  _WheelPainter(this.value);

  @override
  void paint(Canvas canvas, Size size) {
    final r = size.width / 2;
    final center = Offset(r, r);
    final box = Rect.fromCircle(center: center, radius: r);
    canvas.drawCircle(
        center,
        r,
        Paint()
          ..shader =
              const SweepGradient(colors: wheelColors).createShader(box));
    canvas.drawCircle(
        center,
        r,
        Paint()
          ..shader = const RadialGradient(
            colors: [Colors.white, Color(0x00FFFFFF)],
          ).createShader(box));
    canvas.drawCircle(center, r,
        Paint()..color = Colors.black.withValues(alpha: 1 - value.value));

    final spot = center +
        Offset.fromDirection(value.hue * math.pi / 180, value.saturation * r);
    canvas.drawCircle(spot, 15, Paint()..color = Colors.black26);
    canvas.drawCircle(spot, 14, Paint()..color = Colors.white);
    canvas.drawCircle(spot, 11, Paint()..color = value.toColor());
  }

  @override
  bool shouldRepaint(_WheelPainter old) => old.value != value;
}

/// How dark or bright the colour of the wheel is.
class BrightnessSlider extends StatelessWidget {
  final HSVColor value;
  final ValueChanged<HSVColor> onChanged;
  const BrightnessSlider({
    super.key,
    required this.value,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) => Stack(
        alignment: Alignment.center,
        children: [
          Container(
            height: 14,
            margin: const EdgeInsets.symmetric(horizontal: 14),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(7),
              border: Border.all(color: context.colors.fieldBorder),
              gradient: LinearGradient(
                colors: [Colors.black, value.withValue(1).toColor()],
              ),
            ),
          ),
          SliderTheme(
            data: SliderTheme.of(context).copyWith(
              trackHeight: 14,
              activeTrackColor: Colors.transparent,
              inactiveTrackColor: Colors.transparent,
              thumbColor: Colors.white,
              overlayColor: context.colors.text.withValues(alpha: 0.08),
              overlayShape: const RoundSliderOverlayShape(overlayRadius: 14),
              thumbShape: const RoundSliderThumbShape(enabledThumbRadius: 12),
            ),
            child: Slider(
              value: value.value,
              semanticFormatterCallback: (v) =>
                  '${(v * 100).round()}% brightness',
              onChanged: (v) => onChanged(value.withValue(v)),
            ),
          ),
        ],
      );
}
