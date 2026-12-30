import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:deer_bookclub_app/widgets/theme/app_colors.dart';

// Go back button
class GoBackButton extends StatelessWidget {
  final String label;
  final VoidCallback onPressed;

  const GoBackButton({
    super.key,
    required this.label,
    required this.onPressed,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.start,
      children: [
        GestureDetector(
          onTap: onPressed,
          behavior: HitTestBehavior.opaque,
          child: 
          Padding(padding: EdgeInsets.only(left: 0, right: 4, top: 12, bottom: 12),
            child: Row(
              children: [
                Image.asset(
                  'assets/Arrow_back.png',
                  width: 7,
                  height: 12,
                  color: context.colors.text,
                ),
                const SizedBox(width: 12),
                Text(
                  label,
                  style: GoogleFonts.figtree(
                    fontSize: 13,
                    color: context.colors.text,
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}