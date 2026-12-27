import 'package:flutter/material.dart';

/// "Carousel" page transition: the new page slides in from the right while
/// the page underneath drifts a little to the left. Going back reverses it.
/// Use it for every onboarding step:
///   Navigator.push(context, SlideRoute(page: const NextStepPage()));
class SlideRoute<T> extends PageRouteBuilder<T> {
  SlideRoute({required Widget page, String? name})
      : super(
          settings: RouteSettings(name: name),
          transitionDuration: const Duration(milliseconds: 380),
          reverseTransitionDuration: const Duration(milliseconds: 320),
          pageBuilder: (context, animation, secondaryAnimation) => page,
          transitionsBuilder: (context, animation, secondaryAnimation, child) {
            final incoming = CurvedAnimation(
              parent: animation,
              curve: Curves.easeOutCubic,
              reverseCurve: Curves.easeInCubic,
            );
            final outgoing = CurvedAnimation(
              parent: secondaryAnimation,
              curve: Curves.easeOutCubic,
              reverseCurve: Curves.easeInCubic,
            );

            return SlideTransition(
              // this page, when ANOTHER page covers it
              position: Tween<Offset>(
                begin: Offset.zero,
                end: const Offset(-0.22, 0),
              ).animate(outgoing),
              child: SlideTransition(
                // this page, when it arrives
                position: Tween<Offset>(
                  begin: const Offset(1, 0),
                  end: Offset.zero,
                ).animate(incoming),
                child: child,
              ),
            );
          },
        );
}