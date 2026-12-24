import 'package:flutter/material.dart';

/// Wraps any small widget in an invisible, always-tappable box of at least
/// [minSize] x [minSize] (48 is the Material/Android guideline; Apple says 44).
///
/// Use it for checkboxes, small icons, text links, custom toggles — anything
/// built from a plain GestureDetector. Put it in lib/widgets/common/.
///
///   TapTarget(onTap: toggle, child: MySmallIcon())
class TapTarget extends StatelessWidget {
  final VoidCallback? onTap;
  final Widget child;
  final double minSize;
  final AlignmentGeometry alignment;

  const TapTarget({
    super.key,
    required this.child,
    this.onTap,
    this.minSize = 48,
    this.alignment = Alignment.center,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      behavior: HitTestBehavior.opaque, // transparent area still catches taps
      onTap: onTap,
      child: ConstrainedBox(
        constraints: BoxConstraints(minWidth: minSize, minHeight: minSize),
        child: Align(
          alignment: alignment,
          widthFactor: 1,
          heightFactor: 1,
          child: child,
        ),
      ),
    );
  }
}
