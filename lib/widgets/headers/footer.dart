import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

class Footer extends StatelessWidget{
  final String description;
  final String link;
  final VoidCallback onTap;
  final double? spacing;

  const Footer({
    required this.description,
    required this.link,
    required this.onTap,
    this.spacing,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        const SizedBox(height: 35),
                  
        Padding(
          padding: EdgeInsets.only(right: 0, left: 0),
          child: Text(
            description,
            textAlign: TextAlign.center,
            style: GoogleFonts.figtree(
              fontSize: 13,
              color: Colors.black,
            ),
          ),
        ),

        spacing != null
        ? SizedBox(height: spacing!)
        : SizedBox(height: 0),

        GestureDetector(
          onTap: onTap,
          child: Text(
            link,
            style: GoogleFonts.figtree(
              fontSize: 15,
              color: Color(0xFFE74265),
              fontWeight: FontWeight.bold,
            ),
          ),
        ),

        const SizedBox(height: 100),
      ],
    );
  }
}