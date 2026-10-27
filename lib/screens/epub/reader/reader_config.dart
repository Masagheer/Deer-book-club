import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

class ReaderConfig {
  // colors
  static const Color pageColor = Color(0xFFFBF7F2);
  static const Color accent = Color(0xFFE74265);
  static const Color mutedText = Color(0xFFA2A2A2);

  // page layout
  static const double fontSize = 17;
  static const double lineHeight = 1.55;
  static const double hPad = 26;
  static const double topPad = 12;
  static const double footerHeight = 44;
  static const double paraGap = 10;
  static const double headingGap = 22;
  static const double safety = 6; // spare room at the bottom of every page
  static const double bodyLineHeight = fontSize * lineHeight;

  // bars
  static const double topBarHeight = 56;
  static const double bottomBarHeight = 64;
  static const Duration barAnimation = Duration(milliseconds: 260);
  static const Duration barAutoHide = Duration(seconds: 5);

  // text styles
  static TextStyle get bodyStyle => GoogleFonts.breeSerif(
        fontSize: fontSize,
        height: lineHeight,
        color: Colors.black87,
      );

  static TextStyle get headingStyle => GoogleFonts.breeSerif(
        fontSize: fontSize + 5,
        height: 1.3,
        color: Colors.black,
      );
}