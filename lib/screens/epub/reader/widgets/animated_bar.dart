import 'package:flutter/material.dart';

import '../reader_config.dart';

/// Slides + fades a bar in from the top or bottom edge.
class AnimatedBar extends StatelessWidget {
  final bool visible;
  final bool fromTop;
  final Widget child;

  const AnimatedBar({
    super.key,
    required this.visible,
    required this.fromTop,
    required this.child,
  });

  @override
  Widget build(BuildContext context) {
    return Positioned(
      top: fromTop ? 0 : null,
      bottom: fromTop ? null : 0,
      left: 0,
      right: 0,
      child: IgnorePointer(
        ignoring: !visible,
        child: AnimatedSlide(
          offset: visible ? Offset.zero : Offset(0, fromTop ? -1 : 1),
          duration: ReaderConfig.barAnimation,
          curve: Curves.easeOutCubic,
          child: AnimatedOpacity(
            opacity: visible ? 1 : 0,
            duration: ReaderConfig.barAnimation,
            child: child,
          ),
        ),
      ),
    );
  }
}