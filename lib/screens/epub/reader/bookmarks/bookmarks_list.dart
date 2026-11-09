import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import '../models/reader_models.dart';
import '../models/reader_settings.dart';
import '../reader_config.dart';
import '../services/paginator.dart';
import 'bookmarks.dart';

class BookmarksList extends StatelessWidget {
  final ReaderPalette palette;
  final List<ReaderBookmark> bookmarks;
  final List<ReaderPage> pages;
  final void Function(int page) onOpenPage;
  final void Function(ReaderBookmark) onDelete;

  const BookmarksList({
    super.key,
    required this.palette,
    required this.bookmarks,
    required this.pages,
    required this.onOpenPage,
    required this.onDelete,
  });

  @override
  Widget build(BuildContext context) {
    final p = palette;

    if (bookmarks.isEmpty) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(32),
          child: Text(
            'No bookmarks yet.\nTap the bookmark icon in the top bar to save a page.',
            textAlign: TextAlign.center,
            style: GoogleFonts.figtree(fontSize: 14, color: p.muted),
          ),
        ),
      );
    }

    // in book order
    final sorted = [...bookmarks]
      ..sort((a, b) => a.charOffset.compareTo(b.charOffset));

    return ListView.builder(
      itemCount: sorted.length,
      itemBuilder: (context, i) {
        final b = sorted[i];
        final page = Paginator.pageForChar(pages, b.charOffset);
        final d = b.createdAt;

        return InkWell(
          onTap: () => onOpenPage(page),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 12, 4, 12),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Icon(Icons.bookmark,
                    color: ReaderConfig.accent, size: 22),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      if (b.section.isNotEmpty)
                        Text(
                          b.section,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: GoogleFonts.figtree(
                            fontSize: 15,
                            fontWeight: FontWeight.w600,
                            color: p.text,
                          ),
                        ),
                      if (b.excerpt.isNotEmpty) ...[
                        const SizedBox(height: 2),
                        Text(
                          b.excerpt,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: GoogleFonts.figtree(
                            fontSize: 13,
                            color: p.text.withOpacity(0.75),
                          ),
                        ),
                      ],
                      const SizedBox(height: 4),
                      Text(
                        'page ${page + 1}  •  ${d.day}/${d.month}/${d.year}',
                        style: GoogleFonts.figtree(
                          fontSize: 12,
                          color: p.muted,
                        ),
                      ),
                    ],
                  ),
                ),
                IconButton(
                  icon: Icon(Icons.delete_outline, color: p.muted),
                  onPressed: () => onDelete(b),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}