import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

class BookThumbnail extends StatelessWidget {
  final String bookTitle;
  final String bookAuthor;
  final String bookCoverURL;
  final double progress;

  const BookThumbnail({
    super.key,
    required this.bookTitle,
    required this.bookAuthor,
    required this.bookCoverURL,
    required this.progress,
  });

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 130,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [

          /// BOOK COVER + PROGRESS BAR
          Stack(
            children: [

              /// BOOK COVER
              Container(
                width: 130,
                height: 205,
                clipBehavior: Clip.hardEdge,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Image.asset(
                  bookCoverURL,
                  fit: BoxFit.cover,
                ),
              ),

              /// PROGRESS BAR
              Positioned(
                left: 12,
                right: 12,
                bottom: 12,
                child: Stack(
                  children: [

                    /// GREY BACKGROUND
                    Container(
                      height: 5,
                      decoration: BoxDecoration(
                        color: Colors.white.withOpacity(0.35),
                        borderRadius: BorderRadius.circular(20),
                      ),
                    ),

                    /// WHITE PROGRESS
                    FractionallySizedBox(
                      widthFactor: progress,
                      child: Container(
                        height: 5,
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(20),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),

          const SizedBox(height: 8),

          SizedBox(
            width: 130,
            child: Column(
              children: [
                Text(
                  bookTitle,
                  maxLines: 1,
                  softWrap: false,
                  overflow: TextOverflow.ellipsis,
                  textAlign: TextAlign.center,
                  style: GoogleFonts.breeSerif(
                    fontSize: 13,
                    color: Colors.black,
                  ),
                ),

                const SizedBox(height: 2),

                Text(
                  bookAuthor,
                  maxLines: 1,
                  softWrap: false,
                  overflow: TextOverflow.ellipsis,
                  textAlign: TextAlign.center,
                  style: GoogleFonts.figtree(
                    fontSize: 11,
                    color: const Color(0xFFA2A2A2),
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}