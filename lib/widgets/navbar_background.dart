import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

/// The black bar with the dip for the round button. On wide screens only the
/// flat sides get longer, so the bar doesn't grow over half of an iPad.
class NavbarBackground extends StatelessWidget {
  const NavbarBackground({super.key});

  static const double _maxWidth = 460;

  @override
  Widget build(BuildContext context) {
    final screen = MediaQuery.sizeOf(context).width;
    final width = math.min(screen, _maxWidth);
    final side = (screen - width) / 2;
    final bar = SvgPicture.asset(
      'assets/svgs/Curved-Navbar.svg',
      width: width,
      fit: BoxFit.fill,
      alignment: Alignment.center,
    );
    if (side == 0) return bar;

    // the sides reach 1px under the curve, so no line shows between them
    const black = ColoredBox(color: Colors.black);
    return Stack(
      alignment: Alignment.center,
      children: [
        Positioned(left: 0, top: 0, bottom: 0, width: side + 1, child: black),
        Positioned(right: 0, top: 0, bottom: 0, width: side + 1, child: black),
        bar,
      ],
    );
  }
}
