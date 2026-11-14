import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import 'package:deer_bookclub_app/models/book.dart';

import 'book_completion_service.dart';

/// Returns true when a rating was saved.
Future<bool> showRatingPage(
  BuildContext context,
  Book book, {
  int initialStars = 0,
  String initialReview = '',
  bool finished = true,
}) async {
  final saved = await Navigator.of(context).push<bool>(
    MaterialPageRoute(
      fullscreenDialog: true,
      builder: (_) => _RatingPage(
        book: book,
        initialStars: initialStars,
        initialReview: initialReview,
        finished: finished,
      ),
    ),
  );
  return saved == true;
}

class _RatingPage extends StatefulWidget {
  final Book book;
  final int initialStars;
  final String initialReview;
  final bool finished;

  const _RatingPage({
    required this.book,
    required this.initialStars,
    required this.initialReview,
    required this.finished,
  });

  @override
  State<_RatingPage> createState() => _RatingPageState();
}

class _RatingPageState extends State<_RatingPage> {
  static const pink = Color(0xFFE74265);

  late int _stars = widget.initialStars;
  late final TextEditingController _review =
      TextEditingController(text: widget.initialReview);
  bool _saving = false;

  @override
  void dispose() {
    _review.dispose();
    super.dispose();
  }

  Future<void> _done() async {
    if (_stars == 0 || _saving) return;
    setState(() => _saving = true);
    try {
      await BookCompletionService.saveRating(
        book: widget.book,
        stars: _stars,
        review: _review.text,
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

  @override
  Widget build(BuildContext context) {
    final url = widget.book.coverUrl;

    return Scaffold(
      backgroundColor: Colors.white,
      body: SafeArea(
        child: Column(
          children: [
            Align(
              alignment: Alignment.centerRight,
              child: TextButton(
                onPressed: () => Navigator.pop(context, false),
                child: Text('Skip',
                    style: GoogleFonts.figtree(
                        fontSize: 13, color: const Color(0xFF8A8A8A))),
              ),
            ),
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
                        child: (url != null && url.isNotEmpty)
                            ? Image.network(url,
                                fit: BoxFit.cover,
                                errorBuilder: (_, __, ___) => Image.asset(
                                    'assets/bookcover.png',
                                    fit: BoxFit.cover))
                            : Image.asset('assets/bookcover.png',
                                fit: BoxFit.cover),
                      ),
                    ),
                    const SizedBox(height: 14),
                    Text(widget.book.title,
                        textAlign: TextAlign.center,
                        style: GoogleFonts.breeSerif(fontSize: 18)),
                    Text(widget.book.author,
                        style: GoogleFonts.figtree(
                            fontSize: 13, color: const Color(0xFFA2A2A2))),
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
                              color: pink,
                            ),
                          ),
                      ],
                    ),
                    const SizedBox(height: 14),
                    TextField(
                      controller: _review,
                      minLines: 5,
                      maxLines: 8,
                      maxLength: 2000,
                      textCapitalization: TextCapitalization.sentences,
                      cursorColor: pink,
                      decoration: InputDecoration(
                        labelText: 'Book Review (Optional)',
                        alignLabelWithHint: true,
                        counterText: '',
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                        focusedBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                          borderSide: const BorderSide(color: pink),
                        ),
                      ),
                    ),
                    const SizedBox(height: 16),
                  ],
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(24, 8, 24, 16),
              child: SizedBox(
                width: double.infinity,
                height: 52,
                child: FilledButton(
                  style: FilledButton.styleFrom(
                    backgroundColor: pink,
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12)),
                  ),
                  onPressed: _stars == 0 || _saving ? null : _done,
                  child: _saving
                      ? const SizedBox(
                          width: 20,
                          height: 20,
                          child: CircularProgressIndicator(
                              strokeWidth: 2, color: Colors.white))
                      : const Text('Done'),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}