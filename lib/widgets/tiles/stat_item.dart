import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:deer_bookclub_app/widgets/theme/app_colors.dart';

// class StatItem extends StatelessWidget {
//   final String number;
//   final String label;

//   const StatItem({
//     super.key,
//     required this.number,
//     required this.label,
//   });

//   @override
//   Widget build(BuildContext context) {
//     return Column(
//       children: [
//         Text(
//           number,
//           style: GoogleFonts.breeSerif(
//             fontSize: 17,
//           ),
//         ),
//         const SizedBox(height: 0),
//         Text(
//           label,
//           style: GoogleFonts.figtree(
//             fontSize: 13,
//             color: const Color(0xFFA2A2A2),
//           ),
//         ),
//       ],
//     );
//   }
// }

class StatItem extends StatelessWidget{
  final String number;
  final String label;
  final String? icon;

  const StatItem({
    super.key,
    required this.number,
    required this.label,
    this.icon,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        icon != null
        ? SvgPicture.asset(icon!,
        width: 13,
        )
        : SizedBox()
        ,
        SizedBox(width: 10,),
        Column(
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
                color: context.colors.textFaint,
              ),
            ),
          ],
        )
      ],
    );
  }
}