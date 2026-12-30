import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:deer_bookclub_app/widgets/theme/app_colors.dart';

class PastBookCard extends StatelessWidget {
  final String image;
  final String title;
  final String author;
  final double rating;

  const PastBookCard({
    super.key,
    required this.image,
    required this.title,
    required this.author,
    this.rating = 0,
  });

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 100,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Cover
          Stack(
            children: [
              ClipRRect(
                borderRadius: BorderRadius.circular(10),
                child: Image.asset(
                  image,
                  width: 100,
                  height: 155,
                  fit: BoxFit.cover,
                ),
              ),

              // Rating badge
              if (rating > 0)
                Positioned(
                  top: 8,
                  right: 8,
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: Colors.black.withOpacity(0.7),
                      borderRadius: BorderRadius.circular(999),
                    ),
                    child: Row(
                      children: [
                        const Icon(
                          Icons.star_rounded,
                          size: 12,
                          color: Color(0xFFFFD54F),
                        ),

                        const SizedBox(width: 2),

                        Text(
                          rating.toString(),
                          style: GoogleFonts.figtree(
                            fontSize: 11,
                            fontWeight: FontWeight.w600,
                            color: Colors.white,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
            ],
          ),

          const SizedBox(height: 5),

          // Title
          Text(
            title,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: GoogleFonts.breeSerif(
              fontSize: 11,
              color: context.colors.text,
            ),
          ),

          const SizedBox(height: 2),

          // Author
          Text(
            author,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: GoogleFonts.figtree(
              fontSize: 9,
              color: context.colors.textFaint,
            ),
          ),
        ],
      ),
    );
  }
}