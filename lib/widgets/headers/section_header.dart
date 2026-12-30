import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:deer_bookclub_app/widgets/theme/app_colors.dart';

class SectionHeader extends StatelessWidget {
  final String title;
  final String action;
  final VoidCallback onTap;

  const SectionHeader({
    super.key,
    required this.title,
    required this.action,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(
          title,
          style: GoogleFonts.figtree(
            fontSize: 13,
          ),
        ),

        GestureDetector(
          onTap: onTap,
          child: Row(
            children: [
              Text(
                action,
                style: GoogleFonts.figtree(
                  fontSize: 14,
                  color: context.colors.accent,
                ),
              ),

              const SizedBox(width: 6),

              Icon(
                Icons.arrow_forward_ios_rounded,
                size: 13,
                color: context.colors.accent,
              ),
            ],
          ),
        ),
      ],
    );
  }
}