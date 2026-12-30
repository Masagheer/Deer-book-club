import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:deer_bookclub_app/widgets/theme/app_colors.dart';

class EmptyState extends StatelessWidget{
  final String message;
  final String imageURL;

  const EmptyState({
    super.key,
    required this.message,
    required this.imageURL,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Image.asset(
          imageURL,
          height: 185,
        ),

        SizedBox(height: 14),

        Text(
          message,
          textAlign: TextAlign.center,
          style: GoogleFonts.breeSerif(
            fontSize: 22,
            height: 1.0,
            color: context.colors.text,
          ),
        ),
      ],
    );
  }
}