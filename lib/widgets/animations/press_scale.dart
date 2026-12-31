import 'package:flutter/material.dart';

/// Makes its child sink a little while a finger is on it, and spring back.
/// Every bookclub card uses it, so they all feel the same to tap.
class PressScale extends StatefulWidget {
  final VoidCallback? onTap;
  final Widget child;
  const PressScale({super.key, required this.onTap, required this.child});

  @override
  State<PressScale> createState() => _PressScaleState();
}

class _PressScaleState extends State<PressScale>
    with SingleTickerProviderStateMixin {
  late final AnimationController _press = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 90),
    reverseDuration: const Duration(milliseconds: 220),
  );
  late final Animation<double> _scale = Tween<double>(begin: 1, end: 0.95)
      .animate(CurvedAnimation(
          parent: _press,
          curve: Curves.easeOut,
          reverseCurve: Curves.easeInBack));

  @override
  void dispose() {
    _press.dispose();
    super.dispose();
  }

  void _down(TapDownDetails _) => _press.forward();

  /// All the way down first, so a quick tap is seen too.
  void _release() => _press.forward().whenComplete(() {
        if (mounted) _press.reverse();
      });

  @override
  Widget build(BuildContext context) {
    final onTap = widget.onTap;
    return Semantics(
      button: onTap != null,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTapDown: onTap == null ? null : _down,
        onTapUp: onTap == null ? null : (_) => _release(),
        onTapCancel: onTap == null ? null : _release,
        onTap: onTap,
        child: ScaleTransition(scale: _scale, child: widget.child),
      ),
    );
  }
}
