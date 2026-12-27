import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:deer_bookclub_app/widgets/theme/brand_colors.dart';

/// One burst of paper that falls over everything under it. Ignores touches.
class Confetti extends StatefulWidget {
  final List<Color> colors;
  const Confetti({
    super.key,
    this.colors = const [
      kBrandPink,
      kBlush,
      Color(0xFFFFC857),
      Color(0xFF7BC8A4),
      Color(0xFFB79CED),
    ],
  });

  @override
  State<Confetti> createState() => _ConfettiState();
}

class _ConfettiState extends State<Confetti>
    with SingleTickerProviderStateMixin {
  late final _fall = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 3400),
  );

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!MediaQuery.disableAnimationsOf(context) && _fall.isDismissed) {
      _fall.forward();
    }
  }

  @override
  void dispose() {
    _fall.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => IgnorePointer(
    child: CustomPaint(
      size: Size.infinite,
      painter: _ConfettiPainter(_fall, widget.colors),
    ),
  );
}

class _ConfettiPainter extends CustomPainter {
  final Animation<double> fall;
  final List<Color> colors;
  _ConfettiPainter(this.fall, this.colors) : super(repaint: fall);

  @override
  void paint(Canvas canvas, Size size) {
    final t = fall.value;
    if (t == 0 || t == 1) return;
    final random = math.Random(7); // the same pieces on every frame
    final paint = Paint();
    for (var i = 0; i < 90; i++) {
      double r() => random.nextDouble();
      final angle = -math.pi / 2 + (r() - 0.5) * 1.9;
      final speed = size.height * (0.55 + r() * 0.75);
      final spin = r() * 14, sway = r() * 6.28, w = 5 + r() * 6;
      final s = t * 1.9;
      final x =
          size.width / 2 +
          math.cos(angle) * speed * s * 0.55 +
          math.sin(sway + s * 5) * 14;
      final y =
          size.height * 0.42 +
          math.sin(angle) * speed * s * 0.6 +
          size.height * 0.62 * s * s;
      paint.color = colors[i % colors.length].withValues(
        alpha: (1 - (t - 0.75) * 4).clamp(0.0, 1.0),
      );
      canvas.save();
      canvas.translate(x, y);
      canvas.rotate(sway + spin * s);
      canvas.scale(1, math.cos(spin * s).abs() * 0.8 + 0.2); // tumbling
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromCenter(center: Offset.zero, width: w, height: w * 1.5),
          const Radius.circular(1.5),
        ),
        paint,
      );
      canvas.restore();
    }
  }

  @override
  bool shouldRepaint(_ConfettiPainter old) => false;
}
