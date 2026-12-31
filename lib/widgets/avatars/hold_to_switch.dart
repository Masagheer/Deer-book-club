import 'dart:math' as math;

import 'package:deer_bookclub_app/widgets/theme/app_colors.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';


/// Press and hold: the child shrinks while a ring draws around it. When the
/// ring closes the phone buzzes, the child pops and [onHeld] runs.
/// A quick tap runs [onTap] instead.
class HoldToSwitch extends StatefulWidget {
  final Widget child;
  final VoidCallback onTap;
  final Future<void> Function() onHeld;

  const HoldToSwitch({
    super.key,
    required this.child,
    required this.onTap,
    required this.onHeld,
  });

  @override
  State<HoldToSwitch> createState() => _HoldToSwitchState();
}

class _HoldToSwitchState extends State<HoldToSwitch>
    with TickerProviderStateMixin {
  late final AnimationController _ring = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 650),
    reverseDuration: const Duration(milliseconds: 200),
  )..addStatusListener(_onStatus);

  late final AnimationController _pop = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 260),
  );

  bool _fired = false;

  Future<void> _onStatus(AnimationStatus status) async {
    if (status != AnimationStatus.completed || _fired) return;
    _fired = true;
    HapticFeedback.mediumImpact();
    await _pop.forward(from: 0);
    if (!mounted) return;
    await widget.onHeld();
    if (mounted) _ring.reverse();
  }

  void _release({required bool tapped}) {
    if (_fired) return;
    final quick = _ring.value < 0.45;
    _ring.reverse();
    if (tapped && quick) widget.onTap();
  }

  @override
  void dispose() {
    _ring.dispose();
    _pop.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      onTap: widget.onTap,
      onLongPress: () => widget.onHeld(),
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        excludeFromSemantics: true,
        onTapDown: (_) {
          _fired = false;
          _ring.forward(from: 0);
        },
        onTapUp: (_) => _release(tapped: true),
        onTapCancel: () => _release(tapped: false),
        child: AnimatedBuilder(
          animation: Listenable.merge([_ring, _pop]),
          child: widget.child,
          builder: (context, child) {
            final pressed = Curves.easeOut.transform(_ring.value);
            final bounce = math.sin(_pop.value * math.pi) * 0.18;
            return CustomPaint(
              foregroundPainter: _RingPainter(
                ((_ring.value - 0.12) / 0.88).clamp(0.0, 1.0).toDouble(),
                context.colors.brand,
              ),
              child: Transform.scale(
                scale: 1 - pressed * 0.1 + bounce,
                child: child,
              ),
            );
          },
        ),
      ),
    );
  }
}

class _RingPainter extends CustomPainter {
  final double progress;
  final Color color;
  _RingPainter(this.progress, this.color);

  @override
  void paint(Canvas canvas, Size size) {
    if (progress <= 0) return;
    canvas.drawArc(
      (Offset.zero & size).inflate(4),
      -math.pi / 2, // start at 12 o'clock
      math.pi * 2 * progress,
      false,
      Paint()
        ..color = color
        ..style = PaintingStyle.stroke
        ..strokeWidth = 3
        ..strokeCap = StrokeCap.round,
    );
  }

  @override
  bool shouldRepaint(_RingPainter old) => 
      old.progress != progress || old.color != color;
}
