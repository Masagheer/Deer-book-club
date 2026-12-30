import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import 'package:deer_bookclub_app/widgets/club_page/club_section.dart';
import 'package:deer_bookclub_app/widgets/theme/brand_colors.dart';

import 'book_completion_service.dart';
import 'past_book_cover.dart';

class PastBooksSection extends StatelessWidget {
  final List<PastBook> books;
  final void Function(PastBook) onOpen;
  final VoidCallback? onAdd; // set for owners / admins

  const PastBooksSection({super.key, required this.books, required this.onOpen, this.onAdd,});

  @override
  Widget build(BuildContext context) {
    return ClubSection(
      title: 'Past books',
      action: onAdd != null ? 'Add book' : null,
      onAction: onAdd,
      wide: true,
      child: books.isEmpty
          ? Padding(
              padding: const EdgeInsets.symmetric(horizontal: kClubSide),
              child: Text(
                'Books you finish, or add from before, show up here.',
                style: GoogleFonts.figtree(fontSize: 14, color: kHintGrey),
              ),
            )
          : SizedBox(
              // the cover, then two lines of text
              height: 160 + MediaQuery.textScalerOf(context).scale(45),
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.symmetric(horizontal: kClubSide),
                itemCount: books.length,
                separatorBuilder: (_, __) => const SizedBox(width: 12),
                itemBuilder: (_, i) => _cover(books[i]),
              ),
            ),
    );
  }

  Widget _cover(PastBook p) {
    return GestureDetector(
      onTap: () => onOpen(p),
      child: SizedBox(
        width: 98,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Stack(
              children: [
                ClipRRect(
                  borderRadius: BorderRadius.circular(12),
                  child: SizedBox(
                    width: 98,
                    height: 152,
                    child: PastBookCover(p.book),
                  ),
                ),
                if (p.avgRating != null)
                  Positioned(
                    top: 5,
                    right: 5,
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 6, vertical: 2),
                      decoration: BoxDecoration(
                        color: Colors.black54,
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Icon(Icons.star_rounded,
                              size: 12, color: Colors.white),
                          const SizedBox(width: 2),
                          Text(p.avgRating!.toStringAsFixed(1),
                              style: GoogleFonts.breeSerif(
                                  fontSize: 11, color: Colors.white)),
                        ],
                      ),
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 8),
            SizedBox(
              width: 98,
              child: Text(p.book.title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  textAlign: TextAlign.center,
                  style: GoogleFonts.breeSerif(
                      fontSize: 13, color: Colors.black)),
            ),
            SizedBox(
              width: 98,
              child: Text(p.book.author,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  textAlign: TextAlign.center,
                  style: GoogleFonts.figtree(
                      fontSize: 11,
                      color: const Color(0xFFA2A2A2),
                      fontWeight: FontWeight.w600)),
            ),
          ],
        ),
      ),
    );
  }
}