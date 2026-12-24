import 'package:flutter/material.dart';

/// AnimatedSwitcher layout that pins children to the top-left, so cross-fades
/// between different heights don't jump around.
Widget topLeftStackLayout(Widget? current, List<Widget> previous) {
  return Stack(
    alignment: Alignment.topLeft,
    children: <Widget>[...previous, if (current != null) current],
  );
}

/// Smoothly shows / hides a block (fade + slide + size animation).
class Reveal extends StatelessWidget {
  final bool show;
  final Widget child;

  const Reveal({super.key, required this.show, required this.child});

  @override
  Widget build(BuildContext context) {
    return AnimatedSize(
      duration: const Duration(milliseconds: 300),
      curve: Curves.easeOutCubic,
      alignment: Alignment.topCenter,
      child: AnimatedSwitcher(
        duration: const Duration(milliseconds: 260),
        switchInCurve: Curves.easeOutCubic,
        switchOutCurve: Curves.easeIn,
        layoutBuilder: topLeftStackLayout,
        transitionBuilder: (child, animation) => FadeTransition(
          opacity: animation,
          child: SlideTransition(
            position: Tween<Offset>(
              begin: const Offset(0, -0.12),
              end: Offset.zero,
            ).animate(animation),
            child: child,
          ),
        ),
        child: show
            ? KeyedSubtree(key: const ValueKey('shown'), child: child)
            : const SizedBox(
                key: ValueKey('hidden'),
                width: double.infinity,
              ),
      ),
    );
  }
}

