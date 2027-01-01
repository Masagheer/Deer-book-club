import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import 'package:deer_bookclub_app/models/book_progress.dart';
import 'package:deer_bookclub_app/models/home_club.dart';
import 'package:deer_bookclub_app/models/year_end.dart';
import 'package:deer_bookclub_app/widgets/cards/club_result_card.dart';
import 'package:deer_bookclub_app/widgets/home/home_book.dart';
import 'package:deer_bookclub_app/widgets/home/home_section.dart';
import 'package:deer_bookclub_app/widgets/theme/app_colors.dart';
import 'package:deer_bookclub_app/widgets/year_end/avatar_pile.dart';

/// My bookclubs by name. Tapping one shows its people and its books below.
class HomeClubTabs extends StatefulWidget {
  final List<HomeClub> clubs; // at least one
  final Map<String, YearEndMember> people;
  final void Function(HomeClub club) onOpenClub;
  final void Function(HomeClub club, HomeClubBook item) onOpenBook;
  const HomeClubTabs({
    super.key,
    required this.clubs,
    required this.people,
    required this.onOpenClub,
    required this.onOpenBook,
  });

  @override
  State<HomeClubTabs> createState() => _HomeClubTabsState();
}

class _HomeClubTabsState extends State<HomeClubTabs> {
  String? _picked;

  static const _width = 112.0;

  /// "5 members · 2 finished this book"
  String _facts(HomeClub c) {
    final now = c.current;
    return [
      membersLabel(c.memberCount),
      if (now == null)
        'between books'
      else if (now.finishedBy == 0)
        'nobody finished yet'
      else if (now.finishedBy >= c.memberCount)
        'everyone finished this book'
      else
        '${now.finishedBy} finished this book',
    ].join(' · ');
  }

  @override
  Widget build(BuildContext context) {
    final club = widget.clubs.firstWhere((c) => c.id == _picked,
        orElse: () => widget.clubs.first);
    return Padding(
      padding: const EdgeInsets.only(top: 30),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: kHomeSide - 9),
            child: Row(
              children: [
                for (final c in widget.clubs)
                  Semantics(
                    button: true,
                    selected: c.id == club.id,
                    child: GestureDetector(
                      behavior: HitTestBehavior.opaque,
                      onTap: () => setState(() => _picked = c.id),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 9, vertical: 6),
                        child: AnimatedDefaultTextStyle(
                          duration: const Duration(milliseconds: 200),
                          style: GoogleFonts.breeSerif(
                              fontSize: 21,
                              color: c.id == club.id
                                  ? context.colors.text
                                  : context.colors.textFaint),
                          child: Text(c.name),
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ),
          AnimatedSwitcher(
            duration: const Duration(milliseconds: 220),
            child: KeyedSubtree(key: ValueKey(club.id), child: _club(club)),
          ),
        ],
      ),
    );
  }

  Widget _club(HomeClub club) {
    final grey =
        GoogleFonts.figtree(fontSize: 13, color: context.colors.textHint);
    final faces = [for (final id in club.faceIds) ?widget.people[id]];
    final books = [?club.current, ...club.finished];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Semantics(
          button: true,
          child: GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: () => widget.onOpenClub(club),
            child: Padding(
              padding: const EdgeInsets.symmetric(
                  horizontal: kHomeSide, vertical: 6),
              child: Row(
                children: [
                  if (faces.isNotEmpty) ...[
                    AvatarPile(faces, size: 26),
                    const SizedBox(width: 9),
                  ],
                  Expanded(
                    child: Text(_facts(club),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: grey),
                  ),
                  const SizedBox(width: 12),
                  Text('Open',
                      style: GoogleFonts.figtree(
                          fontSize: 13.5,
                          fontWeight: FontWeight.w600,
                          color: context.colors.accent)),
                ],
              ),
            ),
          ),
        ),
        const SizedBox(height: 8),
        if (books.isEmpty)
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: kHomeSide),
            child: Text('No books here yet.', style: grey),
          )
        else
          SizedBox(
            height: homeRowHeight(context, _width),
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: kHomeSide),
              itemCount: books.length,
              separatorBuilder: (_, __) => const SizedBox(width: 14),
              itemBuilder: (_, i) => Align(
                alignment: Alignment.topCenter,
                child: HomeBook(
                  book: books[i].book,
                  width: _width,
                  finished: books[i].mine.status == ReadingStatus.finished,
                  tag: books[i].reading ? 'Reading now' : null,
                  onTap: () => widget.onOpenBook(club, books[i]),
                ),
              ),
            ),
          ),
      ],
    );
  }
}
