import 'dart:io';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import 'package:deer_bookclub_app/widgets/headers/section_header.dart';

import 'book_completion_service.dart';

class PastBooksSection extends StatelessWidget {
  final List<PastBook> books;
  final void Function(PastBook) onOpen;
  final VoidCallback? onAdd; // set for owners / admins

  const PastBooksSection({super.key, required this.books, required this.onOpen, this.onAdd,});

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        SectionHeader(
          title: "Past Books",
          action: onAdd != null ? "Add Book" : "",
          onTap: onAdd ?? () {},
        ),
        const SizedBox(height: 20),
        if (books.isEmpty)
          Text(
            'Books you finish, or add from before, show up here.',
            textAlign: TextAlign.center,
            style: GoogleFonts.figtree(
                fontSize: 12, color: const Color(0xFFA2A2A2)),
          )
        else
          SizedBox(
            height: 205,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              itemCount: books.length,
              separatorBuilder: (_, __) => const SizedBox(width: 10),
              itemBuilder: (_, i) => _cover(books[i]),
            ),
          ),
      ],
    );
  }

  Widget _coverImage(PastBook p) {
    Widget placeholder() =>
        Image.asset('assets/bookplaceholder.png', fit: BoxFit.cover);

    final local = p.book.coverPath;
    if (local != null && File(local).existsSync()) {
      return Image.file(File(local), fit: BoxFit.cover,
          errorBuilder: (_, __, ___) => placeholder());
    }
    final url = p.book.coverUrl;
    if (url != null && url.isNotEmpty) {
      return Image.network(url, fit: BoxFit.cover,
          errorBuilder: (_, __, ___) => placeholder());
    }
    return placeholder();
  }

  Widget _cover(PastBook p) {
    final url = p.book.coverUrl;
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
                    child: _coverImage(p),
                    // child: (url != null && url.isNotEmpty)
                    //     ? Image.network(url,
                    //         fit: BoxFit.cover,
                    //         errorBuilder: (_, __, ___) => Image.asset(
                    //             'assets/bookplaceholder.png',
                    //             fit: BoxFit.cover))
                    //     : Image.asset('assets/bookplaceholder.png',
                    //         fit: BoxFit.cover),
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