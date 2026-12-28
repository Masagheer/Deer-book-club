import 'dart:math' as math;

import 'package:flutter/material.dart';

/// The widest a page's content gets. On an iPad it stays in a column of this
/// width in the middle, while headers and backgrounds still fill the screen.
const double kPageWidth = 700;

/// The headers start this far from the top of the screen...
const double _headerTop = 40;

/// ...and pages leave this much room for the status bar at the very least.
const double _minTopInset = 47;

/// How wide a page's content is on this screen.
double pageWidth(BuildContext context) =>
    math.min(MediaQuery.sizeOf(context).width, kPageWidth);

/// Where a header's buttons start. Lower on iPhones with a tall notch or
/// Dynamic Island, so nothing hides behind it. (The island ends about 11 above
/// the end of the safe area.)
double headerTop(BuildContext context) =>
    math.max(_headerTop, MediaQuery.paddingOf(context).top - 10);

/// Goes around the whole app (MaterialApp's builder). It changes what SafeArea
/// leaves free, so every page fits without its own iPad code:
///  - wide screens get empty room left and right of the content
///  - screens without a notch keep enough room below the header
///
/// Popups have their own width, so a SafeArea inside one needs
/// `left: false, right: false`.
class ScreenFit extends StatelessWidget {
  final Widget child;
  const ScreenFit({super.key, required this.child});

  @override
  Widget build(BuildContext context) {
    final media = MediaQuery.of(context);
    final side = math.max(0.0, (media.size.width - kPageWidth) / 2);
    EdgeInsets fit(EdgeInsets p) => p.copyWith(
          top: math.max(p.top, _minTopInset),
          left: math.max(p.left, side),
          right: math.max(p.right, side),
        );
    return MediaQuery(
      data: media.copyWith(
        padding: fit(media.padding),
        viewPadding: fit(media.viewPadding),
      ),
      child: child,
    );
  }
}
