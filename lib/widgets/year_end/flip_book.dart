import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';

/// Moves a [FlipBook] from outside, for "Next" and "Back" buttons.
class FlipBookController {
  _FlipBookState? _state;
  void turnTo(int page) => _state?._turnTo(page);
}

/// Pages that turn like paper. Swipe and the page curls under your finger, or
/// turn it with a [FlipBookController]. Every page stays alive while it is
/// one of the two you can see.
class FlipBook extends StatefulWidget {
  final int count;
  final Widget Function(BuildContext context, int page) itemBuilder;
  final ValueChanged<int> onPageChanged;
  final FlipBookController controller;
  final int initialPage;

  /// The back of a page, seen while it turns.
  final Color Function(int page) paper;
  final double radius;
  final Duration duration;

  const FlipBook({
    super.key,
    required this.count,
    required this.itemBuilder,
    required this.onPageChanged,
    required this.controller,
    required this.paper,
    this.initialPage = 0,
    this.radius = 0,
    this.duration = const Duration(milliseconds: 750),
  });

  @override
  State<FlipBook> createState() => _FlipBookState();
}

class _FlipBookState extends State<FlipBook>
    with SingleTickerProviderStateMixin {
  // 2.3 = page 2 is 30% turned over, showing page 3 under it
  late final AnimationController _position = AnimationController.unbounded(
    vsync: this,
    value: widget.initialPage.toDouble(),
  );
  late int _page = widget.initialPage;
  double? _dragFrom;

  @override
  void initState() {
    super.initState();
    widget.controller._state = this;
  }

  @override
  void didUpdateWidget(FlipBook old) {
    super.didUpdateWidget(old);
    old.controller._state = null;
    widget.controller._state = this;
  }

  @override
  void dispose() {
    if (widget.controller._state == this) widget.controller._state = null;
    _position.dispose();
    super.dispose();
  }

  void _turnTo(int page) {
    final to = page.clamp(0, widget.count - 1);
    // jumping far away turns just one page
    if ((to - _position.value).abs() > 1) {
      _position.value = to > _position.value ? to - 1.0 : to + 1.0;
    }
    if (to != _page) {
      _page = to;
      widget.onPageChanged(to);
    }
    _position.animateTo(
      to.toDouble(),
      duration: MediaQuery.disableAnimationsOf(context)
          ? Duration.zero
          : widget.duration,
      curve: Curves.easeInOutCubic,
    );
  }

  void _dragStart(DragStartDetails _) {
    _position.stop();
    _dragFrom = _position.value.roundToDouble();
  }

  void _dragUpdate(DragUpdateDetails d) {
    final from = _dragFrom;
    if (from == null) return;
    _position.value = (_position.value - d.delta.dx / context.size!.width)
        .clamp(math.max(0.0, from - 1), math.min(widget.count - 1.0, from + 1));
  }

  void _dragEnd(DragEndDetails d) {
    final from = _dragFrom;
    if (from == null) return;
    _dragFrom = null;
    final speed = d.velocity.pixelsPerSecond.dx;
    final moved = _position.value - from;
    var to = from;
    if (moved > 0.3 || (moved > 0.02 && speed < -350)) to = from + 1;
    if (moved < -0.3 || (moved < -0.02 && speed > 350)) to = from - 1;
    _turnTo(to.round());
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onHorizontalDragStart: _dragStart,
      onHorizontalDragUpdate: _dragUpdate,
      onHorizontalDragEnd: _dragEnd,
      onHorizontalDragCancel: () => _dragEnd(DragEndDetails()),
      child: AnimatedBuilder(
        animation: _position,
        builder: (context, _) {
          final top = _position.value.floor().clamp(0, widget.count - 1);
          final turn = (_position.value - top).clamp(0.0, 1.0);
          final turning = turn > 0.0005 && top + 1 < widget.count;
          return Stack(
            fit: StackFit.expand,
            children: [
              if (turning) _sheet(top + 1, null),
              _sheet(top, turning ? turn : null),
              if (turning)
                IgnorePointer(
                  child: CustomPaint(
                    painter: _CurlPainter(
                      turn,
                      widget.paper(top),
                      widget.radius,
                    ),
                  ),
                ),
            ],
          );
        },
      ),
    );
  }

  // The same widgets around every page, so a page keeps its state when it
  // goes from "underneath" to "on top".
  Widget _sheet(int page, double? turn) => ClipPath(
    key: ValueKey(page),
    clipper: _SheetClipper(turn, widget.radius),
    child: RepaintBoundary(child: widget.itemBuilder(context, page)),
  );
}

/// Where the paper folds. Everything right of the fold line is lifted and
/// mirrored to the left of it.
class _Fold {
  final Offset point; // on the fold line
  final Offset normal; // points to the lifted side
  _Fold._(this.point, this.normal);

  factory _Fold(double turn, Size size) {
    // starts at the bottom corner, is straight again when the page lands
    final tilt = 0.42 * math.sin(math.pi * math.pow(turn, 0.7));
    final normal = Offset(math.cos(tilt), math.sin(tilt));
    return _Fold._(
      Offset(size.width * (1 - turn), size.height * (0.62 - 0.12 * turn)),
      normal,
    );
  }

  double side(Offset p) =>
      (p.dx - point.dx) * normal.dx + (p.dy - point.dy) * normal.dy;

  /// The part of the page on one side of the fold.
  List<Offset> cut(Size size, {required bool lifted}) {
    final corners = [
      Offset.zero,
      Offset(size.width, 0),
      Offset(size.width, size.height),
      Offset(0, size.height),
    ];
    double s(Offset p) => lifted ? side(p) : -side(p);
    final out = <Offset>[];
    for (var i = 0; i < 4; i++) {
      final a = corners[i], b = corners[(i + 1) % 4];
      final sa = s(a), sb = s(b);
      if (sa >= 0) out.add(a);
      if ((sa > 0 && sb < 0) || (sa < 0 && sb > 0)) {
        out.add(Offset.lerp(a, b, sa / (sa - sb))!);
      }
    }
    return out;
  }
}

Path _pagePath(Size size, double radius) => Path()
  ..addRRect(
    RRect.fromRectAndRadius(Offset.zero & size, Radius.circular(radius)),
  );

class _SheetClipper extends CustomClipper<Path> {
  final double? turn;
  final double radius;
  _SheetClipper(this.turn, this.radius);

  @override
  Path getClip(Size size) {
    final page = _pagePath(size, radius);
    if (turn == null) return page;
    final flat = _Fold(turn!, size).cut(size, lifted: false);
    if (flat.length < 3) return Path();
    return Path.combine(
      PathOperation.intersect,
      page,
      Path()..addPolygon(flat, true),
    );
  }

  @override
  bool shouldReclip(_SheetClipper old) =>
      old.turn != turn || old.radius != radius;
}

class _CurlPainter extends CustomPainter {
  final double turn;
  final Color paper;
  final double radius;
  _CurlPainter(this.turn, this.paper, this.radius);

  @override
  void paint(Canvas canvas, Size size) {
    final fold = _Fold(turn, size);
    final page = _pagePath(size, radius);
    final lifted = fold.cut(size, lifted: true);
    if (lifted.length < 3) return;
    final strength = math.sin(math.pi * turn).clamp(0.0, 1.0);

    // a gradient running away from the fold line, [length] long
    ui.Shader across(
      double length,
      List<Color> colors, [
      List<double>? stops,
    ]) => ui.Gradient.linear(
      fold.point,
      fold.point + fold.normal * length,
      colors,
      stops,
    );

    // the shadow the lifted sheet drops on the next page
    canvas.save();
    canvas.clipPath(page);
    canvas.drawPath(
      Path()..addPolygon(lifted, true),
      Paint()
        ..shader = across(size.width * 0.28, [
          Colors.black.withValues(alpha: 0.30 * strength),
          Colors.black.withValues(alpha: 0.0),
        ]),
    );
    canvas.restore();

    // the back of the sheet
    final back = Path.combine(
      PathOperation.intersect,
      page,
      Path()..addPolygon(lifted, true),
    ).transform(_mirrorMatrix(fold));
    canvas.drawShadow(
      back,
      Colors.black.withValues(alpha: 0.5),
      9 * strength,
      true,
    );
    canvas.drawPath(back, Paint()..color = paper);
    canvas.drawPath(
      back,
      Paint()
        ..shader = across(
          -size.width * 0.42,
          [
            Colors.black.withValues(alpha: 0.20),
            Colors.white.withValues(alpha: 0.32),
            Colors.black.withValues(alpha: 0.05),
            Colors.black.withValues(alpha: 0.0),
          ],
          const [0, 0.16, 0.45, 1],
        ),
    );
  }

  /// Reflection across the fold line, as a matrix.
  static Float64List _mirrorMatrix(_Fold f) {
    final n = f.normal;
    final d = f.point.dx * n.dx + f.point.dy * n.dy;
    return (Matrix4.identity()
          ..setEntry(0, 0, 1 - 2 * n.dx * n.dx)
          ..setEntry(0, 1, -2 * n.dx * n.dy)
          ..setEntry(1, 0, -2 * n.dx * n.dy)
          ..setEntry(1, 1, 1 - 2 * n.dy * n.dy)
          ..setEntry(0, 3, 2 * d * n.dx)
          ..setEntry(1, 3, 2 * d * n.dy))
        .storage;
  }

  @override
  bool shouldRepaint(_CurlPainter old) =>
      old.turn != turn || old.paper != paper;
}
