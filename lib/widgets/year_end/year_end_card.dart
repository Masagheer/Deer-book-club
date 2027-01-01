import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import 'package:deer_bookclub_app/models/year_end.dart';
import 'package:deer_bookclub_app/screens/year_end/year_end_page.dart';
import 'package:deer_bookclub_app/services/year_end_service.dart';
import 'package:deer_bookclub_app/widgets/animations/fade_slide_in.dart';
import 'package:deer_bookclub_app/widgets/cards/club_result_card.dart';
import 'package:deer_bookclub_app/widgets/year_end/avatar_pile.dart';
import 'package:deer_bookclub_app/widgets/year_end/book_cover.dart';
import 'package:deer_bookclub_app/widgets/theme/app_colors.dart';

/// "Year-end voting is open" on the home page and on a bookclub's page. Loads
/// itself, and takes no room when there is nothing to vote on.
class YearEndCards extends StatefulWidget {
  final String? clubId; // null = every club I'm in
  final EdgeInsets padding;
  const YearEndCards({super.key, this.clubId, this.padding = EdgeInsets.zero});

  @override
  State<YearEndCards> createState() => _YearEndCardsState();
}

class _YearEndCardsState extends State<YearEndCards>
    with WidgetsBindingObserver {
  List<YearEndRound> _rounds = const [];
  int _shown = 0;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    YearEndService.changes.addListener(_load);
    _load();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    YearEndService.changes.removeListener(_load);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) _load();
  }

  Future<void> _load() async {
    try {
      final id = widget.clubId;
      final rounds = id == null
          ? await YearEndService.mine()
          : [await YearEndService.load(id)].nonNulls.toList();
      if (mounted) {
        setState(
          () => _rounds = [
            for (final r in rounds)
              if (r.books.isNotEmpty && !r.closed) r,
          ],
        );
      }
    } catch (e) {
      debugPrint('YEAR-END CARD ERROR: $e'); // offline: keep what's there
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_rounds.isEmpty) return const SizedBox.shrink();
    return Padding(
      padding: widget.padding,
      child: FadeSlideIn(
        child: _rounds.length == 1
            ? YearEndCard(_rounds.first)
            : Column(
                children: [
                  SizedBox(
                    height: YearEndCard.height,
                    child: PageView(
                      onPageChanged: (i) => setState(() => _shown = i),
                      children: [for (final r in _rounds) YearEndCard(r)],
                    ),
                  ),
                  const SizedBox(height: 8),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      for (var i = 0; i < _rounds.length; i++)
                        AnimatedContainer(
                          duration: const Duration(milliseconds: 220),
                          margin: const EdgeInsets.symmetric(horizontal: 3),
                          width: i == _shown ? 16 : 6,
                          height: 6,
                          decoration: BoxDecoration(
                            color: i == _shown ? context.colors.brand : context.colors.inkLine,
                            borderRadius: BorderRadius.circular(3),
                          ),
                        ),
                    ],
                  ),
                ],
              ),
      ),
    );
  }
}

/// What a round says, by how far it is. [short] is the button for a small row.
({String title, String line, String button, String short}) yearEndText(
  YearEndRound round,
) {
  final voted = '${round.votedCount} of ${round.members.length} voted';
  return switch (round.phase) {
    YearEndPhase.soon => (
      title: 'Year-end voting opens soon',
      line: yearEndWhen(round.opensAt),
      button: 'See schedule',
      short: 'See',
    ),
    YearEndPhase.open => (
      title: 'Year-end voting is open',
      line: voted,
      button: 'Vote now',
      short: 'Vote',
    ),
    YearEndPhase.voted => (
      title: 'Your vote is in',
      line: voted,
      button: 'View premiere',
      short: 'View',
    ),
    YearEndPhase.counting => (
      title: 'The premiere is next',
      line: yearEndWhen(round.premiereAt),
      button: 'View countdown',
      short: 'View',
    ),
    YearEndPhase.live => (
      title: 'The results are live',
      line: 'Watch it together',
      button: 'Join live',
      short: 'Join',
    ),
    YearEndPhase.replay => (
      title: 'Our ${round.year} in books',
      line: 'Relive the reveal',
      button: 'Watch replay',
      short: 'Watch',
    ),
  };
}

class YearEndCard extends StatelessWidget {
  final YearEndRound round;
  static const height = 156.0;
  const YearEndCard(this.round, {super.key});

  void _open(BuildContext context) => Navigator.push(
    context,
    MaterialPageRoute(builder: (_) => YearEndPage(clubId: round.clubId)),
  );

  @override
  Widget build(BuildContext context) {
    final t = yearEndText(round);
    final voters = round.members.where((m) => m.voted).toList();
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: () => _open(context),
      child: Container(
        height: height,
        padding: const EdgeInsets.fromLTRB(8, 12, 14, 12),
        decoration: BoxDecoration(
          color: context.colors.blushSoft,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: context.colors.pinkTintBorder),
        ),
        child: Row(
          children: [
            CoverFan(round.books, coverWidth: 56),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    '${round.clubName}  /  ${round.year}'.toUpperCase(),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: GoogleFonts.figtree(fontSize: 11, color: context.colors.accentDeep),
                  ),
                  const SizedBox(height: 2),
                  Expanded(
                    child: Align(
                      alignment: Alignment.centerLeft,
                      child: Text(
                        t.title,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: GoogleFonts.breeSerif(
                          fontSize: 18,
                          height: 1.15,
                          color: context.colors.ink,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 4),
                  Row(
                    children: [
                      if (voters.isNotEmpty) ...[
                        AvatarPile(voters, size: 22, ring: context.colors.blushSoft),
                        const SizedBox(width: 6),
                      ],
                      Expanded(
                        child: Text(
                          t.line,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: GoogleFonts.figtree(
                            fontSize: 12,
                            height: 1.6,
                            color: context.colors.inkSoft,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  MiniGradientButton(
                    label: t.button,
                    width: double.infinity,
                    onTap: () => _open(context),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
