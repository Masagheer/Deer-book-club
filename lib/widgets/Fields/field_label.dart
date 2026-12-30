import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:deer_bookclub_app/widgets/theme/app_colors.dart';

/// Small label above a field: "Gender (optional)", "Bio (optional)"...
class FieldLabel extends StatelessWidget {
  final String text;
  const FieldLabel(this.text, {super.key});

  @override
  Widget build(BuildContext context) {
    return Text(
      text,
      style: GoogleFonts.figtree(
        fontSize: 14,
        fontWeight: FontWeight.w500,
        color: context.colors.text.withValues(alpha: 0.7),
      ),
    );
  }
}