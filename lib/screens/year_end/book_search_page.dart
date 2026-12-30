import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import 'package:deer_bookclub_app/models/year_end.dart';
import 'package:deer_bookclub_app/screens/year_end/year_end_scaffold.dart';
import 'package:deer_bookclub_app/widgets/Fields/search_bar.dart';
import 'package:deer_bookclub_app/widgets/buttons/animated_gradient_button.dart';
import 'package:deer_bookclub_app/widgets/year_end/book_cover.dart';
import 'package:deer_bookclub_app/widgets/theme/app_colors.dart';

/// Every book the club finished this year, for when there are too many covers
/// to fit on a page. Pops the chosen book.
class BookSearchPage extends StatefulWidget {
  final YearEndRound round;
  final String? selected;
  const BookSearchPage({super.key, required this.round, this.selected});

  @override
  State<BookSearchPage> createState() => _BookSearchPageState();
}

class _BookSearchPageState extends State<BookSearchPage> {
  late String? _picked = widget.selected;
  String _query = '';

  @override
  Widget build(BuildContext context) {
    final all = widget.round.books;
    final q = _query.trim().toLowerCase();
    final found = [
      for (final b in all)
        if (b.title.toLowerCase().contains(q) ||
            b.author.toLowerCase().contains(q))
          b,
    ];

    return YearEndScaffold(
      title: 'Search books',
      scroll: false,
      bottom: [
        AnimatedGradientButton(
          label: 'Use selected book',
          enabled: _picked != null,
          onPressed: () =>
              Navigator.pop(context, all.firstWhere((b) => b.id == _picked)),
        ),
      ],
      child: ListView(
        padding: const EdgeInsets.fromLTRB(24, 12, 24, 12),
        children: [
          Text(
            'Find a book',
            style: GoogleFonts.breeSerif(fontSize: 28, color: context.colors.ink),
          ),
          Text(
            '${all.length} finished in ${widget.round.year}, newest first',
            style: GoogleFonts.figtree(fontSize: 13, color: context.colors.inkSoft),
          ),
          const SizedBox(height: 14),
          CustomBookclubSearchBar(
            placeholder: 'Search by title or author',
            onSearch: (v) => setState(() => _query = v),
          ),
          const SizedBox(height: 10),
          if (found.isEmpty)
            Padding(
              padding: const EdgeInsets.only(top: 50),
              child: Text(
                'No book matches that.',
                textAlign: TextAlign.center,
                style: GoogleFonts.figtree(fontSize: 14, color: context.colors.inkSoft),
              ),
            ),
          for (final b in found)
            GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: () => setState(() => _picked = b.id),
              child: Container(
                padding: const EdgeInsets.symmetric(vertical: 10),
                decoration: BoxDecoration(
                  border: Border(bottom: BorderSide(color: context.colors.fieldBorder)),
                ),
                child: Row(
                  children: [
                    BookCover(b, width: 40),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            b.title,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: GoogleFonts.figtree(
                              fontSize: 15,
                              fontWeight: FontWeight.w600,
                              color: context.colors.ink,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            b.author,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: GoogleFonts.figtree(
                              fontSize: 13,
                              color: context.colors.inkSoft,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 10),
                    Icon(
                      _picked == b.id
                          ? Icons.check_circle_rounded
                          : Icons.circle_outlined,
                      size: 26,
                      color: context.colors.accent,
                    ),
                  ],
                ),
              ),
            ),
        ],
      ),
    );
  }
}
