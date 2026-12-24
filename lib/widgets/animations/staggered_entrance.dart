import 'package:flutter/material.dart';

/// Fades + slides a child up while [parent] runs between [start] and [end].
/// Drive a whole page with ONE AnimationController and different intervals.
class StaggeredEntrance extends StatefulWidget {
  final Animation<double> parent;
  final double start;
  final double end;
  final double dy;
  final Widget child;

  const StaggeredEntrance({
    super.key,
    required this.parent,
    required this.start,
    required this.end,
    required this.child,
    this.dy = 0.10,
  });

  @override
  State<StaggeredEntrance> createState() => _StaggeredEntranceState();
}

class _StaggeredEntranceState extends State<StaggeredEntrance> {
  late final CurvedAnimation _curved = CurvedAnimation(
    parent: widget.parent,
    curve: Interval(widget.start, widget.end, curve: Curves.easeOutCubic),
  );

  @override
  void dispose() {
    _curved.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return FadeTransition(
      opacity: _curved,
      child: SlideTransition(
        position: Tween<Offset>(
          begin: Offset(0, widget.dy),
          end: Offset.zero,
        ).animate(_curved),
        child: widget.child,
      ),
    );
  }
}
