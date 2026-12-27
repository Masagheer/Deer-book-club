import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:deer_bookclub_app/models/club_draft.dart';
import 'package:deer_bookclub_app/screens/bookclub/completion/add_past_book_page.dart';
import 'package:deer_bookclub_app/screens/bookclub/completion/book_completion_service.dart';
import 'package:deer_bookclub_app/widgets/cards/option_card.dart';
import 'package:deer_bookclub_app/widgets/layout/step_page.dart';
import 'package:deer_bookclub_app/widgets/theme/brand_colors.dart';
import 'package:deer_bookclub_app/widgets/transitions/slide_route.dart';
import 'create_club_flow.dart';
import 'package:deer_bookclub_app/services/image_cache.dart';

/// Create a bookclub: books the group already read before using the app.
class ClubPastBooksPage extends StatefulWidget {
  final ClubDraft draft;
  const ClubPastBooksPage({super.key, required this.draft});

  @override
  State<ClubPastBooksPage> createState() => _ClubPastBooksPageState();
}

class _ClubPastBooksPageState extends State<ClubPastBooksPage> {
  List<PastBook> _books = [];

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      final books = await BookCompletionService.loadPastBooks(widget.draft.id!);
      if (mounted) setState(() => _books = books);
    } catch (e) {
      debugPrint('CLUB PAST BOOKS ERROR: $e');
    }
  }

  Future<void> _add() async {
    final added = await Navigator.push<bool>(
      context,
      SlideRoute<bool>(page: AddPastBookPage(bookclubId: widget.draft.id!)),
    );
    if (added == true) _load();
  }

  void _next() => openNextClubStep(context, widget.draft, ClubStep.pastBooks);

  Widget _cover(PastBook b, double width) {
    final url = b.book.coverUrl ?? '';
    Widget fallback() =>
        Image.asset('assets/bookplaceholder.png', fit: BoxFit.cover);
    return SizedBox(
      width: width,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(8),
            child: SizedBox(
              width: width,
              height: width * 1.5,
              child: url.isEmpty
                  ? fallback()
                  : Image(image: netImage(url),
                      fit: BoxFit.cover,
                      errorBuilder: (_, __, ___) => fallback()),
            ),
          ),
          const SizedBox(height: 6),
          Text(b.book.title,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: GoogleFonts.figtree(fontSize: 12.5, height: 1.25)),
        ],
      ),
    );
  }

  Widget _addTile(double width) => GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: _add,
        child: Container(
          width: width,
          height: width * 1.5,
          decoration: BoxDecoration(
            color: kPinkTint,
            borderRadius: BorderRadius.circular(8),
            border: Border.all(color: kPinkTintBorder, width: 1.2),
          ),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Icon(Icons.add_rounded, color: kBrandPink, size: 28),
              const SizedBox(height: 4),
              Text('Add a book',
                  style: GoogleFonts.figtree(
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                      color: kBrandPink)),
            ],
          ),
        ),
      );

  @override
  Widget build(BuildContext context) {
    final d = widget.draft;
    return StepPage(
      eyebrow: 'Past books',
      title: 'Already read some books together?',
      subtitle:
          'If your bookclub was active before Deer Bookclub, you can add the books you read outside the app, so your history comes with you.',
      step: d.number(ClubStep.pastBooks),
      total: d.total,
      buttonLabel: 'Continue',
      onButton: _next,
      onSkip: _next,
      children: [
        LayoutBuilder(
          builder: (context, c) {
            final w = (c.maxWidth - 28) / 3;
            return Wrap(
              spacing: 14,
              runSpacing: 16,
              children: [_addTile(w), for (final b in _books) _cover(b, w)],
            );
          },
        ),
        const SizedBox(height: 22),
        const InfoNote(
          icon: Icons.history_edu_rounded,
          title: 'Brand new bookclub? Skip this',
          body:
              'You can add past books whenever you like from the Past Books shelf on your bookclub\'s page. Books you finish in the app land there on their own.',
        ),
      ],
    );
  }
}
