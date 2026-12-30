import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';

import 'package:deer_bookclub_app/models/year_end.dart';
import 'package:deer_bookclub_app/screens/year_end/book_search_page.dart';
import 'package:deer_bookclub_app/screens/year_end/year_end_scaffold.dart';
import 'package:deer_bookclub_app/services/year_end_service.dart';
import 'package:deer_bookclub_app/widgets/buttons/animated_gradient_button.dart';
import 'package:deer_bookclub_app/widgets/layout/step_page.dart' show showNote;
import 'package:deer_bookclub_app/widgets/popups/bookclub_popup.dart';
import 'package:deer_bookclub_app/widgets/theme/brand_colors.dart';
import 'package:deer_bookclub_app/widgets/year_end/avatar_pile.dart' show PopIn;
import 'package:deer_bookclub_app/widgets/year_end/book_cover.dart';
import 'package:deer_bookclub_app/widgets/year_end/flip_book.dart';
import 'package:deer_bookclub_app/widgets/theme/app_colors.dart';

/// The ballot: a book with one question on each page, and the review on the
/// last one. Picking a cover stamps it and turns the page. Pops true once the
/// vote is in.
class BallotPage extends StatefulWidget {
  final YearEndRound round;
  const BallotPage({super.key, required this.round});

  @override
  State<BallotPage> createState() => _BallotPageState();
}

class _BallotPageState extends State<BallotPage> {
  final _book = FlipBookController();
  Map<String, String> _votes = {}; // question id -> book id
  int _page = 0;
  bool _editing = false; // came from the review, so go back there
  bool _sending = false;
  Timer? _turn;

  YearEndRound get round => widget.round;
  List<YearEndQuestion> get _questions => round.questions;
  bool get _reviewing => _page == _questions.length;

  @override
  void initState() {
    super.initState();
    YearEndService.loadDraft(round).then((d) {
      if (mounted && _votes.isEmpty) setState(() => _votes = d);
    });
  }

  @override
  void dispose() {
    _turn?.cancel();
    super.dispose();
  }

  void _go(int page) {
    _turn?.cancel();
    _book.turnTo(page);
  }

  void _next() => _go(_editing ? _questions.length : _page + 1);

  void _pick(YearEndQuestion q, YearEndBook b) {
    HapticFeedback.lightImpact();
    setState(() => _votes = {..._votes, q.id!: b.id});
    YearEndService.saveDraft(round, _votes);
    // long enough to see the stamp land
    _turn?.cancel();
    final page = _page;
    _turn = Timer(const Duration(milliseconds: 750), () {
      if (mounted && _page == page) _next();
    });
  }

  void _skip() {
    final id = _questions[_page].id;
    if (_votes.containsKey(id)) {
      setState(() => _votes = {..._votes}..remove(id));
      YearEndService.saveDraft(round, _votes);
    }
    _next();
  }

  Future<void> _search(YearEndQuestion q) async {
    _turn?.cancel();
    final book = await Navigator.push<YearEndBook>(
      context,
      MaterialPageRoute(
        builder: (_) => BookSearchPage(round: round, selected: _votes[q.id]),
      ),
    );
    if (book != null && mounted) _pick(q, book);
  }

  void _confirm() => showModalBottomSheet(
    context: context,
    backgroundColor: Colors.transparent,
    isScrollControlled: true,
    builder: (sheet) => BookclubLeavePopup(
      question: 'Submit your vote? You can\'t change it after this.',
      firstButtonText: 'Submit',
      secondButtonText: 'Keep editing',
      firstButtonOnPressed: () {
        Navigator.pop(sheet);
        _submit();
      },
      secondButtonOnPressed: () => Navigator.pop(sheet),
    ),
  );

  Future<void> _submit() async {
    if (_sending) return;
    setState(() => _sending = true);
    try {
      await YearEndService.submit(round, _votes);
      HapticFeedback.mediumImpact();
      if (mounted) Navigator.pop(context, true);
    } catch (e) {
      debugPrint('SUBMIT VOTE ERROR: $e');
      if (!mounted) return;
      setState(() => _sending = false);
      showNote(context, YearEndService.explain(e)); // the picks stay saved
    }
  }

  @override
  Widget build(BuildContext context) {
    final n = _questions.length;
    return PopScope(
      // Android's back button turns back a page before it leaves
      canPop: _page == 0 && !_sending,
      onPopInvokedWithResult: (popped, _) {
        if (!popped && !_sending) _go(_page - 1);
      },
      child: YearEndScaffold(
        scroll: false,
        bottom: [
          _Dots(count: n + 1, page: _page),
          const SizedBox(height: 14),
          if (_reviewing)
            AnimatedGradientButton(
              label: 'Submit vote',
              loading: _sending,
              enabled: _votes.isNotEmpty,
              onPressed: _confirm,
            )
          else
            Row(
              children: [
                YearEndLink(
                  'Back',
                  onTap: _page == 0 ? null : () => _go(_page - 1),
                ),
                const SizedBox(width: 10),
                YearEndLink('Skip', onTap: _skip),
                const SizedBox(width: 18),
                Expanded(
                  child: AnimatedGradientButton(
                    label: _editing || _page == n - 1 ? 'Review' : 'Next',
                    enabled: _votes.containsKey(_questions[_page].id),
                    onPressed: _next,
                  ),
                ),
              ],
            ),
        ],
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 6),
          child: FlipBook(
            controller: _book,
            count: n + 1,
            radius: 15,
            paper: (_) => context.colors.cream,
            onPageChanged: (p) => setState(() {
              _page = p;
              if (p == n) _editing = false;
            }),
            itemBuilder: (context, i) => _Paper(
              child: i == n
                  ? _Review(
                      round: round,
                      votes: _votes,
                      onEdit: (q) {
                        _editing = true;
                        _go(q);
                      },
                    )
                  : _QuestionPage(
                      number: i + 1,
                      total: n,
                      question: _questions[i],
                      books: round.books,
                      picked: _votes[_questions[i].id],
                      onPick: (b) => _pick(_questions[i], b),
                      onSearch: () => _search(_questions[i]),
                    ),
            ),
          ),
        ),
      ),
    );
  }
}

class _Paper extends StatelessWidget {
  final Widget child;
  const _Paper({required this.child});

  @override
  Widget build(BuildContext context) => DecoratedBox(
    decoration: BoxDecoration(
      color: context.colors.cream,
      borderRadius: BorderRadius.circular(15),
      border: Border.all(color: context.colors.inkLine, width: 0.8),
    ),
    child: Stack(
      children: [
        // the margin line near the spine
        Positioned(
          left: 10,
          top: 13,
          bottom: 13,
          width: 1,
          child: ColoredBox(color: context.colors.blush),
        ),
        Positioned.fill(child: child),
      ],
    ),
  );
}

class _Dots extends StatelessWidget {
  final int count;
  final int page;
  const _Dots({required this.count, required this.page});

  @override
  Widget build(BuildContext context) => Row(
    mainAxisAlignment: MainAxisAlignment.center,
    children: [
      for (var i = 0; i < count; i++)
        AnimatedContainer(
          duration: const Duration(milliseconds: 250),
          margin: const EdgeInsets.symmetric(horizontal: 5),
          width: 7,
          height: 7,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: i == page
                ? kBrandPink
                : i < page
                ? context.colors.blush
                : context.colors.inkLine,
          ),
        ),
    ],
  );
}

class _QuestionPage extends StatelessWidget {
  final int number, total;
  final YearEndQuestion question;
  final List<YearEndBook> books;
  final String? picked;
  final ValueChanged<YearEndBook> onPick;
  final VoidCallback onSearch;

  static const _shown = 6;

  const _QuestionPage({
    required this.number,
    required this.total,
    required this.question,
    required this.books,
    required this.picked,
    required this.onPick,
    required this.onSearch,
  });

  @override
  Widget build(BuildContext context) {
    // the newest books, plus the picked one when it came from the search
    final visible = books.take(_shown).toList();
    final chosen = books.where((b) => b.id == picked).firstOrNull;
    if (chosen != null && !visible.contains(chosen)) visible.last = chosen;

    return LayoutBuilder(
      builder: (context, box) {
        final coverWidth = ((box.maxWidth - 46 - 20) / 3).clamp(60.0, 130.0);
        return SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(23, 18, 23, 14),
          child: Column(
            children: [
              YearEndHeading(
                'Question $number of $total',
                question.title,
                question.quote == null
                    ? 'Pick one book from this year.'
                    : '“${question.quote}”',
              ),
              const SizedBox(height: 18),
              Wrap(
                alignment: WrapAlignment.center,
                spacing: 10,
                runSpacing: 12,
                children: [
                  for (final b in visible)
                    _Choice(
                      book: b,
                      width: coverWidth,
                      picked: b.id == picked,
                      faded: picked != null && b.id != picked,
                      onTap: () => onPick(b),
                    ),
                ],
              ),
              if (books.length > 1) ...[
                const SizedBox(height: 6),
                YearEndLink(
                  books.length > _shown
                      ? 'Search all ${books.length} books'
                      : 'Search books',
                  onTap: onSearch,
                ),
              ] else ...[
                const SizedBox(height: 18),
                Text(
                  'Only one book was finished this year. You can still skip.',
                  textAlign: TextAlign.center,
                  style: GoogleFonts.figtree(fontSize: 13, color: context.colors.inkSoft),
                ),
              ],
            ],
          ),
        );
      },
    );
  }
}

/// A cover that lifts when it is picked and gets stamped with a heart.
class _Choice extends StatelessWidget {
  final YearEndBook book;
  final double width;
  final bool picked, faded;
  final VoidCallback onTap;

  const _Choice({
    required this.book,
    required this.width,
    required this.picked,
    required this.faded,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    const move = Duration(milliseconds: 320);
    return Semantics(
      button: true,
      selected: picked,
      label: '${book.title} by ${book.author}',
      excludeSemantics: true,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: SizedBox(
          width: width,
          child: Column(
            children: [
              AnimatedOpacity(
                duration: move,
                opacity: faded ? 0.55 : 1,
                child: AnimatedSlide(
                  duration: move,
                  curve: Curves.easeOutBack,
                  offset: Offset(0, picked ? -0.035 : 0),
                  child: AnimatedScale(
                    duration: move,
                    curve: Curves.easeOutBack,
                    scale: picked ? 1.05 : 1,
                    child: Stack(
                      clipBehavior: Clip.none,
                      children: [
                        BookCover(book, width: width),
                        if (picked)
                          Positioned(
                            right: -4,
                            bottom: -4,
                            child: PopIn(
                              delayMs: 120,
                              child: Transform.rotate(
                                angle: -0.2,
                                child: Container(
                                  width: 38,
                                  height: 38,
                                  decoration: BoxDecoration(
                                    color: kBrandPink,
                                    shape: BoxShape.circle,
                                    border: Border.all(
                                      color: Colors.white,
                                      width: 3,
                                    ),
                                  ),
                                  child: const Icon(
                                    Icons.favorite_rounded,
                                    size: 18,
                                    color: Colors.white,
                                  ),
                                ),
                              ),
                            ),
                          ),
                      ],
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 8),
              Text(
                book.title,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                textAlign: TextAlign.center,
                style: GoogleFonts.figtree(
                  fontSize: 12.5,
                  height: 1.25,
                  color: context.colors.ink,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _Review extends StatelessWidget {
  final YearEndRound round;
  final Map<String, String> votes;
  final ValueChanged<int> onEdit;
  const _Review({
    required this.round,
    required this.votes,
    required this.onEdit,
  });

  @override
  Widget build(BuildContext context) {
    final books = {for (final b in round.books) b.id: b};
    return ListView(
      padding: const EdgeInsets.fromLTRB(23, 18, 18, 18),
      children: [
        const YearEndHeading(
          'Last page',
          'Review your answers',
          'Your picks stay private until the results.',
        ),
        const SizedBox(height: 8),
        for (final (i, q) in round.questions.indexed)
          GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: () => onEdit(i),
            child: Container(
              padding: const EdgeInsets.symmetric(vertical: 9),
              decoration: BoxDecoration(
                border: Border(bottom: BorderSide(color: context.colors.fieldBorder)),
              ),
              child: Row(
                children: [
                  if (books[votes[q.id]] case final b?)
                    BookCover(b, width: 26)
                  else
                    Container(
                      width: 26,
                      height: 26 * BookCover.ratio,
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(4),
                        border: Border.all(color: context.colors.inkLine),
                      ),
                    ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          q.title,
                          style: GoogleFonts.figtree(
                            fontSize: 14.5,
                            fontWeight: FontWeight.w600,
                            color: context.colors.ink,
                          ),
                        ),
                        Text(
                          books[votes[q.id]]?.title ?? 'Skipped',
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
                  const SizedBox(width: 8),
                  Text(
                    votes[q.id] == null ? 'Answer' : 'Edit',
                    style: GoogleFonts.figtree(fontSize: 13, color: context.colors.accentDeep),
                  ),
                ],
              ),
            ),
          ),
      ],
    );
  }
}
