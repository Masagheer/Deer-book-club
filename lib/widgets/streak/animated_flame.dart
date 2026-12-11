import 'dart:math' as math;

import 'package:flutter/material.dart';

/// A flame that sways and flickers, with rising sparks. Drawn in code,
/// so there is no image or animation file to manage.
class AnimatedFlame extends StatefulWidget {
  final double size; // height
  final bool lit; // false = grey, for "no streak yet"
  const AnimatedFlame({super.key, this.size = 120, this.lit = true});

  @override
  State<AnimatedFlame> createState() => _AnimatedFlameState();
}

class _AnimatedFlameState extends State<AnimatedFlame>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 2200),
  )..repeat();

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: widget.size * 0.78,
      height: widget.size,
      child: AnimatedBuilder(
        animation: _c,
        builder: (_, __) =>
            CustomPaint(painter: _FlamePainter(_c.value, widget.lit)),
      ),
    );
  }
}

class _FlamePainter extends CustomPainter {
  final double t;
  final bool lit;
  _FlamePainter(this.t, this.lit);

  static Path _shape() => Path()
    ..moveTo(50, 125)
    ..cubicTo(15, 125, 4, 95, 20, 66)
    ..cubicTo(29, 50, 41, 40, 38, 12)
    ..cubicTo(56, 26, 60, 40, 62, 54)
    ..cubicTo(67, 47, 71, 38, 68, 26)
    ..cubicTo(90, 48, 99, 76, 86, 100)
    ..cubicTo(78, 118, 66, 125, 50, 125)
    ..close();

  Paint _grad(List<Color> colors) => Paint()
    ..shader = LinearGradient(
      begin: Alignment.topCenter,
      end: Alignment.bottomCenter,
      colors: colors,
    ).createShader(const Rect.fromLTWH(0, 0, 100, 130));

  @override
  void paint(Canvas canvas, Size size) {
    final s = math.min(size.width / 100, size.height / 130);
    canvas.save();
    canvas.translate((size.width - 100 * s) / 2, 0);
    canvas.scale(s, s);

    final twoPi = math.pi * 2;

    // soft shadow under the flame
    canvas.drawOval(
      Rect.fromCenter(center: const Offset(50, 128), width: 60, height: 8),
      Paint()
        ..color = (lit ? const Color(0xFFE74265) : const Color(0xFF9E9E9E))
            .withOpacity(0.18),
    );

    // sway and flicker, pivoting on the base
    canvas.translate(50, 125);
    canvas.rotate(math.sin(t * twoPi) * 0.045);
    canvas.scale(1, 1 + math.sin(t * twoPi * 2) * 0.025);
    canvas.translate(-50, -125);

    // outer flame
    canvas.drawPath(
      _shape(),
      _grad(lit
          ? const [Color(0xFFF2593F), Color(0xFFE74265)]
          : const [Color(0xFFD2D2D2), Color(0xFFB8B8B8)]),
    );

    // inner flame, sways out of step with the outer one
    final m = Matrix4.translationValues(0, -6, 0)
      ..translate(50.0, 125.0)
      ..scale(0.58, 0.55)
      ..rotateZ(math.sin(t * twoPi + 1.2) * 0.08)
      ..translate(-50.0, -125.0);
    canvas.drawPath(
      _shape().transform(m.storage),
      _grad(lit
          ? const [Color(0xFFFFB347), Color(0xFFFF8A3D)]
          : const [Color(0xFFE6E6E6), Color(0xFFD8D8D8)]),
    );

    // glowing core
    final pulse = 1 + math.sin(t * twoPi * 2 + 0.6) * 0.1;
    canvas.drawOval(
      Rect.fromCenter(
          center: const Offset(50, 103), width: 15 * pulse, height: 21 * pulse),
      Paint()..color = lit ? const Color(0xFFFFF1CC) : const Color(0xFFF5F5F5),
    );

    // sparks drifting up
    if (lit) {
      for (int i = 0; i < 3; i++) {
        final phase = (t + i / 3) % 1.0;
        canvas.drawCircle(
          Offset(50 + (i - 1) * 20 + math.sin(phase * 6 + i) * 5,
              100 - phase * 95),
          2.4 * (1 - phase) + 0.4,
          Paint()
            ..color = const Color(0xFFFFB347).withOpacity((1 - phase) * 0.9),
        );
      }
    }
    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant _FlamePainter old) =>
      old.t != t || old.lit != lit;
}