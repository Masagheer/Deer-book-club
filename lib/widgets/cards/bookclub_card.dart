import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:flutter_svg/flutter_svg.dart';

// Bookclub card
class BookclubCard extends StatelessWidget {
  final String bookclubName;
  final String bookclubImage;
  final int? currentBookx;
  final bool isCreator;
  final VoidCallback onTap;

  const BookclubCard({
    super.key,
    required this.bookclubName,
    required this.bookclubImage,
    required this.onTap,
    required this.isCreator,
    this.currentBookx,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,

      child: Container(
        height: 68,
        padding: const EdgeInsets.symmetric(
          horizontal: 10,
          vertical: 10,
        ),

        decoration: BoxDecoration(
          color: Colors.white,

          borderRadius: BorderRadius.circular(10),

          border: Border.all(
            color: Colors.black.withOpacity(0.08),
            width: 1.2,
          ),
        ),

        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            Row(
              children: [
                Container(
                  width: 45,
                  height: 45,
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(999),
                  ),
                  child: Image.asset(bookclubImage,
                  fit: BoxFit.cover,
                  ),
                ),
                const SizedBox(width: 10),
                Column(
                  mainAxisAlignment: MainAxisAlignment.center, // ← center vertically
                  crossAxisAlignment: CrossAxisAlignment.start, // ← align left
                  children: [
                    Text(bookclubName,
                      style: GoogleFonts.breeSerif(
                        fontSize: 13,
                        color: Colors.black,
                      ),
                    ),
                    currentBookx != null // ← flipped from == to !=
                    ? Text(
                      currentBookx == 1
                      ? "$currentBookx book currently being read"
                      : "$currentBookx books currently being read",
                      style: GoogleFonts.figtree(
                        fontSize: 10,
                        color: Color(0xFFA2A2A2),
                      ),
                    )
                    : SizedBox(),
                  ],
                ),
              ],
            ),

            isCreator
            ? GestureDetector(
              onTap: () {
                
              },
              child: SvgPicture.asset('assets/svgs/edit_pen.svg',
              width: 15,
              ),
            )
            : SizedBox(),

            // SizedBox(width: 5,),
            
          ],
        ),
      ),
    );
  }
}