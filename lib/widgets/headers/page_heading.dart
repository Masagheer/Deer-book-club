import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:deer_bookclub_app/widgets/theme/app_colors.dart';

// Heading & Subtitle
class HeadingAndSubtitle extends StatelessWidget{
  final String heading;
  final String subtitle;

  const HeadingAndSubtitle({
    super.key,
    required this.heading,
    required this.subtitle,
  });

  @override
  Widget build(BuildContext context){
    return Column(
      mainAxisAlignment: MainAxisAlignment.start,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // heading
        Text(heading,
        style: GoogleFonts.breeSerif(
          color: context.colors.text,
          fontSize: 28
        ),
        ),

        // Subtitle
        Text(subtitle,
        style: GoogleFonts.figtree(
          color: context.colors.textFaint,
          fontSize: 17,
          fontWeight: FontWeight.bold,
          ),
        ),
      ],
    );
  }
}