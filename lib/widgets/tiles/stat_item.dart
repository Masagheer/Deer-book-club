import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

class StatItem extends StatelessWidget {
  final String number;
  final String label;

  const StatItem({
    super.key,
    required this.number,
    required this.label,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Text(
          number,
          style: GoogleFonts.breeSerif(
            fontSize: 17,
          ),
        ),
        const SizedBox(height: 0),
        Text(
          label,
          style: GoogleFonts.figtree(
            fontSize: 13,
            color: const Color(0xFFA2A2A2),
          ),
        ),
      ],
    );
  }
}