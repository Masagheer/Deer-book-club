import 'package:flutter/material.dart';

class ReaderConfig {
  static const Color accent = Color(0xFFE74265);
  static const Color accentColor = accent;
    static const Color searchHit = Color(0x80FF9800); // the "you searched this" highlight

  // base text size and spacing (the settings scale these)
  static const double baseFontSize = 17;
  static const double baseLineHeight = 1.55;

  // page layout
  static const double hPad = 26;
  static const double leftPad = 26;
  static const double rightPad = 8;
  static const double noteGutter = 18; // room for the little note icons
  static const double topPad = 12;
  static const double footerHeight = 44;
  static const double paraGap = 10;
  static const double headingGap = 22;
  static const double safety = 6; // spare room at the bottom of every page

  // bars
  static const double topBarHeight = 56;
  static const double bottomBarHeight = 64;
  static const Duration barAnimation = Duration(milliseconds: 260);
  static const Duration barAutoHide = Duration(seconds: 5);
}