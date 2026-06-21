import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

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
                  color: const Color(0xFFE74265),
                ),
              ),

              const SizedBox(width: 6),

              const Icon(
                Icons.arrow_forward_ios_rounded,
                size: 13,
                color: Color(0xFFE74265),
              ),
            ],
          ),
        ),
      ],
    );
  }
}