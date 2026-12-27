import 'dart:math' as math;

import 'package:flutter/material.dart';

import 'package:deer_bookclub_app/screens/year_end/recap/recap_story.dart';
import 'package:deer_bookclub_app/widgets/theme/brand_colors.dart';

/// The colours of one slide. Slides take turns, so no two in a row match.
class RecapLook {
  final Color paper, ink, soft, shape;
  const RecapLook(this.paper, this.ink, this.soft, this.shape);

  bool get dark => ink.computeLuminance() > 0.5;

  static const pink = RecapLook(
    kBrandDark,
    Colors.white,
    Color(0xFFFFE1E4),
    Color(0xFFD94767),
  );
  static const cream = RecapLook(
    Color(0xFFFFF4EC),
    kInk,
    kInkSoft,
    Color(0xFFFCE8E2),
  );
  static const plum = RecapLook(
    Color(0xFF3B1730),
    Colors.white,
    Color(0xFFEBCFDD),
    Color(0xFF5A2547),
  );
  static const sun = RecapLook(
    Color(0xFFFFC857),
    kInk,
    Color(0xFF5C4100),
    Color(0xFFFFDA8A),
  );
  static const sky = RecapLook(
    Color(0xFFBFD9F5),
    kInk,
    Color(0xFF3C4D61),
    Color(0xFFD8E9FB),
  );
  static const forest = RecapLook(
    Color(0xFF17463F),
    Colors.white,
    Color(0xFFC9E8DD),
    Color(0xFF23625A),
  );
  static const _turns = [pink, sun, plum, sky, forest, cream];

  /// Charts always sit on cream, where their colours can be told apart.
  static List<RecapLook> forStory(List<RecapSlide> slides) {
    final looks = <RecapLook>[];
    var i = 0;
    for (final s in slides) {
      if (s is OpeningSlide || s is FinaleSlide) {
        looks.add(pink);
      } else if (s is OutcomeSlide || s is GenreSlide) {
        looks.add(cream);
      } else {
        do {
          i++;
        } while (looks.isNotEmpty && _turns[i % 6] == looks.last ||
            _turns[i % 6] == cream);
        looks.add(_turns[i % 6]);
      }
    }
    return looks;
  }
}

/// Big slow shapes behind a slide: rings, waves, sun rays or bubbles.
class RecapBackdrop extends StatefulWidget {
  final RecapLook look;
  final int pattern;
  const RecapBackdrop({super.key, required this.look, required this.pattern});

  @override
  State<RecapBackdrop> createState() => _RecapBackdropState();
}

class _RecapBackdropState extends State<RecapBackdrop>
    with SingleTickerProviderStateMixin {
  late final _drift = AnimationController(
    vsync: this,
    duration: const Duration(seconds: 20),
  );

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    MediaQuery.disableAnimationsOf(context) ? _drift.stop() : _drift.repeat();
  }

  @override
  void dispose() {
    _drift.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => RepaintBoundary(
    child: CustomPaint(
      size: Size.infinite,
      painter: _BackdropPainter(_drift, widget.look, widget.pattern % 4),
    ),
  );
}

class _BackdropPainter extends CustomPainter {
  final Animation<double> drift;
  final RecapLook look;
  final int pattern;
  _BackdropPainter(this.drift, this.look, this.pattern) : super(repaint: drift);

  @override
  void paint(Canvas canvas, Size size) {
    final t = drift.value * 2 * math.pi;
    final w = size.width, h = size.height;
    canvas.drawRect(Offset.zero & size, Paint()..color = look.paper);
    canvas.clipRect(Offset.zero & size);
    final fill = Paint()..color = look.shape;

    switch (pattern) {
      case 0: // rings growing out of a corner
        final line = Paint()
          ..color = look.shape
          ..style = PaintingStyle.stroke
          ..strokeWidth = w * 0.075;
        for (var i = 0; i < 7; i++) {
          // seven laps of one ring's width, so the loop has no seam
          canvas.drawCircle(
            Offset(w * 0.95, h * 0.06),
            w * 0.16 * (i + (drift.value * 7) % 1),
            line,
          );
        }
      case 1: // waves at the bottom and the top
        for (final top in [true, false]) {
          final path = Path()..moveTo(0, top ? 0 : h);
          for (var x = 0.0; x <= w + 8; x += 8) {
            final wave =
                math.sin(x / w * 2 * math.pi + t * 2) * h * 0.025 +
                math.sin(x / w * 4 * math.pi - t) * h * 0.012;
            path.lineTo(x, (top ? h * 0.13 : h * 0.83) + wave);
          }
          path
            ..lineTo(w, top ? 0 : h)
            ..close();
          canvas.drawPath(path, fill);
        }
      case 2: // turning rays
        final c = Offset(w / 2, h * 0.45);
        final r = h;
        for (var i = 0; i < 12; i++) {
          final a = i * math.pi / 6 + t / 12;
          canvas.drawPath(
            Path()
              ..moveTo(c.dx, c.dy)
              ..lineTo(c.dx + r * math.cos(a), c.dy + r * math.sin(a))
              ..lineTo(
                c.dx + r * math.cos(a + math.pi / 12),
                c.dy + r * math.sin(a + math.pi / 12),
              )
              ..close(),
            fill,
          );
        }
      default: // floating bubbles
        const spots = [
          (0.05, 0.12, 0.34),
          (0.95, 0.30, 0.22),
          (0.12, 0.88, 0.26),
          (0.92, 0.94, 0.38),
        ];
        for (final (i, (x, y, r)) in spots.indexed) {
          canvas.drawCircle(
            Offset(
              w * x + math.sin(t + i * 1.7) * w * 0.05,
              h * y + math.cos(t + i) * h * 0.025,
            ),
            w * r,
            fill,
          );
        }
    }
  }

  @override
  bool shouldRepaint(_BackdropPainter old) =>
      old.look != look || old.pattern != pattern;
}
