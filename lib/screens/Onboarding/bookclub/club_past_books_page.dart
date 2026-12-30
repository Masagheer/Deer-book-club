import 'package:flutter/material.dart';
import 'package:deer_bookclub_app/models/club_draft.dart';
import 'package:deer_bookclub_app/screens/bookclub/completion/add_past_book_page.dart';
import 'package:deer_bookclub_app/screens/bookclub/completion/book_completion_service.dart';
import 'package:deer_bookclub_app/widgets/bookclub/past_books_grid.dart';
import 'package:deer_bookclub_app/widgets/cards/option_card.dart';
import 'package:deer_bookclub_app/widgets/layout/step_page.dart';
import 'package:deer_bookclub_app/widgets/transitions/slide_route.dart';
import 'create_club_flow.dart';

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
        PastBooksGrid(books: _books, onAdd: _add),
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
