import 'package:flutter/material.dart';

class AcornIcon extends StatelessWidget {
  final double size;
  const AcornIcon({super.key, this.size = 22});

  @override
  Widget build(BuildContext context) =>
      CustomPaint(size: Size(size, size * 1.1), painter: _AcornPainter());
}

class _AcornPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width, h = size.height;
    canvas.drawRect(
      Rect.fromLTWH(w * .46, h * .02, w * .08, h * .18),
      Paint()..color = const Color(0xFF6B4423),
    );
    canvas.drawRRect(
      RRect.fromRectAndCorners(
        Rect.fromLTWH(w * .15, h * .35, w * .7, h * .62),
        topLeft: Radius.circular(w * .1),
        topRight: Radius.circular(w * .1),
        bottomLeft: Radius.circular(w * .35),
        bottomRight: Radius.circular(w * .35),
      ),
      Paint()..color = const Color(0xFFD9A066),
    );
    canvas.drawRRect(
      RRect.fromRectAndCorners(
        Rect.fromLTWH(w * .05, h * .15, w * .9, h * .3),
        topLeft: Radius.circular(w * .45),
        topRight: Radius.circular(w * .45),
        bottomLeft: Radius.circular(w * .12),
        bottomRight: Radius.circular(w * .12),
      ),
      Paint()..color = const Color(0xFF8B5A2B),
    );
  }

  @override
  bool shouldRepaint(covariant CustomPainter old) => false;
}