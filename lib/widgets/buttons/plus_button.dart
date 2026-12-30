import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:deer_bookclub_app/widgets/theme/app_colors.dart';

// Add Button
class PlusButton extends StatelessWidget {
  final String label;
  final VoidCallback onTap;

  const PlusButton({
    super.key,
    required this.label,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,

      child: Container(
        height: 68,
        padding: const EdgeInsets.symmetric(horizontal: 22),

        decoration: BoxDecoration(
          color: context.colors.card,

          borderRadius: BorderRadius.circular(10),

          border: Border.all(
            color: context.colors.text.withOpacity(0.08),
            width: 1.2,
          ),
        ),

        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [

            /// Empty space to keep title centered
            const SizedBox(width: 42),

            Text(
              label,
              style: GoogleFonts.breeSerif(
                fontSize: 15,
                color: context.colors.text,
              ),
            ),

            const SizedBox(width: 18),

            /// Pink Plus Button
            PlusCircle(size: 25,),
          ],
        ),
      ),
    );
  }
}

class PlusCircle extends StatelessWidget{
  final double size;

  const PlusCircle({
    required this.size
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,

      decoration: BoxDecoration(
        color: const Color(0xFFE74265),
        shape: BoxShape.circle,

        boxShadow: [
          BoxShadow(
            color: const Color(0xFFE74265).withOpacity(0.35),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),

      child: Center(
        child: SvgPicture.asset(
          'assets/svgs/plus.svg',
          width: 10,
        ),
      ),
    );
  }
}