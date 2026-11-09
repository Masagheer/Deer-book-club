import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import '../models/reader_models.dart';
import '../models/reader_settings.dart';
import '../services/paginator.dart';
import 'highlights.dart';

class HighlightsList extends StatelessWidget {
  final ReaderPalette palette;
  final List<ReaderHighlight> highlights;
  final List<ReaderPage> pages;
  final String Function(int page) sectionOf;
  final void Function(int page) onOpenPage;
  final void Function(ReaderHighlight) onDelete;

  const HighlightsList({
    super.key,
    required this.palette,
    required this.highlights,
    required this.pages,
    required this.sectionOf,
    required this.onOpenPage,
    required this.onDelete,
  });

  @override
  Widget build(BuildContext context) {
    final p = palette;

    if (highlights.isEmpty) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(32),
          child: Text(
            'No highlights yet.\nPress and hold on the text to highlight it.',
            textAlign: TextAlign.center,
            style: GoogleFonts.figtree(fontSize: 14, color: p.muted),
          ),
        ),
      );
    }

    // in book order
    final sorted = [...highlights]..sort((a, b) => a.start.compareTo(b.start));

    return ListView.builder(
      itemCount: sorted.length,
      itemBuilder: (context, i) {
        final h = sorted[i];
        final page = Paginator.pageForChar(pages, h.start);
        final section = sectionOf(page);
        final d = h.createdAt;

        return InkWell(
          onTap: () => onOpenPage(page),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 12, 4, 12),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // color bar
                Container(
                  width: 4,
                  height: 52,
                  decoration: BoxDecoration(
                    color: kHighlightColors[h.colorIndex % kHighlightColors.length],
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      if (section.isNotEmpty)
                        Text(
                          section,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: GoogleFonts.figtree(
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                            color: p.muted,
                          ),
                        ),
                      const SizedBox(height: 3),
                      Text(
                        h.text,
                        maxLines: 3,
                        overflow: TextOverflow.ellipsis,
                        style: GoogleFonts.figtree(
                          fontSize: 14,
                          color: p.text,
                        ),
                      ),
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
                  onPressed: () => onDelete(h),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}