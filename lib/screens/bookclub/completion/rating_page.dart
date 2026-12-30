import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import 'package:deer_bookclub_app/models/book.dart';

import 'book_completion_service.dart';
import 'past_book_cover.dart';
import 'package:deer_bookclub_app/widgets/buttons/gradient_button.dart';
import 'package:deer_bookclub_app/widgets/headers/go_back_header_tab.dart';
import 'package:deer_bookclub_app/widgets/theme/app_colors.dart';

/// Returns true when a rating was saved.
///
/// [prompted] is true when the app opened this by itself after a book: the
/// header then offers "Skip" next to "Go Back".
Future<bool> showRatingPage(
  BuildContext context,
  Book book, {
  int initialStars = 0,
  bool finished = true,
  bool prompted = true,
}) async {
  final saved = await Navigator.of(context).push<bool>(
    MaterialPageRoute(
      fullscreenDialog: true,
      builder: (_) => _RatingPage(
        book: book,
        initialStars: initialStars,
        finished: finished,
        prompted: prompted,
      ),
    ),
  );
  return saved == true;
}

class _RatingPage extends StatefulWidget {
  final Book book;
  final int initialStars;
  final bool finished;
  final bool prompted;

  const _RatingPage({
    required this.book,
    required this.initialStars,
    required this.finished,
    required this.prompted,
  });

  @override
  State<_RatingPage> createState() => _RatingPageState();
}

class _RatingPageState extends State<_RatingPage> {
  late int _stars = widget.initialStars;
  bool _saving = false;

  Future<void> _done() async {
    if (_stars == 0 || _saving) return;
    setState(() => _saving = true);
    try {
      await BookCompletionService.saveRating(
        book: widget.book,
        stars: _stars,
      );
      if (mounted) Navigator.pop(context, true);
    } catch (e) {
      debugPrint('SAVE RATING ERROR: $e');
      if (!mounted) return;
      setState(() => _saving = false);
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Could not save your rating.')),
      );
    }
  }

  void _leave() => Navigator.pop(context, false);

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: context.colors.page,
      body: Stack(
        children: [
          SafeArea(
            child: Column(
              children: [
                SizedBox(height: GoBackHeaderTab.room(context)),
                Expanded(
                  child: SingleChildScrollView(
                    padding: const EdgeInsets.symmetric(horizontal: 24),
                    child: Column(
                      children: [
                        ClipRRect(
                          borderRadius: BorderRadius.circular(10),
                          child: SizedBox(
                            width: 150,
                            height: 230,
                            child: PastBookCover(widget.book),
                          ),
                        ),
                        const SizedBox(height: 14),
                        Text(widget.book.title,
                            textAlign: TextAlign.center,
                            style: GoogleFonts.breeSerif(fontSize: 18)),
                        Text(widget.book.author,
                            style: GoogleFonts.figtree(
                                fontSize: 13, color: context.colors.textFaint)),
                        const SizedBox(height: 16),
                        Text(
                          widget.finished
                              ? 'Congratulations! You have finished your book.\nAdd a rating:'
                              : 'Add a rating:',
                          textAlign: TextAlign.center,
                          style: GoogleFonts.figtree(fontSize: 14),
                        ),
                        const SizedBox(height: 6),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            for (int i = 1; i <= 5; i++)
                              IconButton(
                                iconSize: 40,
                                padding: EdgeInsets.zero,
                                constraints: const BoxConstraints(
                                    minWidth: 48, minHeight: 48),
                                onPressed: () => setState(() => _stars = i),
                                icon: Icon(
                                  i <= _stars
                                      ? Icons.star_rounded
                                      : Icons.star_outline_rounded,
                                  color: context.colors.accent,
                                ),
                              ),
                          ],
                        ),
                        const SizedBox(height: 16),
                      ],
                    ),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(24, 8, 24, 16),
                  child: GradientButton(
                    label: 'Done',
                    loading: _saving,
                    enabled: _stars > 0,
                    onPressed: _done,
                  ),
                ),
              ],
            ),
          ),
          GoBackHeaderTab(
            pageName: 'Rate Book',
            goBackLabel: 'Go Back',
            onPressed: _leave,
            actionLabel: widget.prompted ? 'Skip' : null,
            onActionPressed: _leave,
          ),
        ],
      ),
    );
  }
}
