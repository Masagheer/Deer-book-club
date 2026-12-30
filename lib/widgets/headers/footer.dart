import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:deer_bookclub_app/widgets/theme/app_colors.dart';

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
        const SizedBox(height: 20),
                  
        Padding(
          padding: EdgeInsets.only(right: 0, left: 0),
          child: Text(
            description,
            textAlign: TextAlign.center,
            style: GoogleFonts.figtree(
              fontSize: 13,
              color: context.colors.text,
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
              color: context.colors.accent,
              fontWeight: FontWeight.bold,
            ),
          ),
        ),

        const SizedBox(height: 20),
      ],
    );
  }
}