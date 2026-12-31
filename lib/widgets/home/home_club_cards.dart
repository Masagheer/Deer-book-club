import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import 'package:deer_bookclub_app/models/book.dart';
import 'package:deer_bookclub_app/models/book_progress.dart';
import 'package:deer_bookclub_app/models/home_club.dart';
import 'package:deer_bookclub_app/models/year_end.dart';
import 'package:deer_bookclub_app/screens/bookclub/completion/past_book_cover.dart';
import 'package:deer_bookclub_app/widgets/avatars/club_avatar.dart';
import 'package:deer_bookclub_app/widgets/cards/club_result_card.dart';
import 'package:deer_bookclub_app/widgets/theme/app_colors.dart';
import 'package:deer_bookclub_app/widgets/year_end/avatar_pile.dart';

import 'home_section.dart';

class _Cover extends StatelessWidget {
  final Book book;
  final double width;
  const _Cover(this.book, {required this.width});

  @override
  Widget build(BuildContext context) => ClipRRect(
        borderRadius: BorderRadius.circular(width > 60 ? 12 : 6),
        child: SizedBox(
            width: width, height: width * 1.5, child: PastBookCover(book)),
      );
}

/// The book one of my clubs reads now, with a button to go on reading.
class ReadingNowCard extends StatelessWidget {
  final HomeClub club;
  final HomeClubBook item;
  final VoidCallback onRead;
  final VoidCallback onOpenClub;
  const ReadingNowCard({
    super.key,
    required this.club,
    required this.item,
    required this.onRead,
    required this.onOpenClub,
  });

  @override
  Widget build(BuildContext context) {
    final started = item.mine.status == ReadingStatus.reading;
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: onRead,
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: context.colors.blushSoft,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: context.colors.pinkTintBorder),
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _Cover(item.book, width: 104),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  GestureDetector(
                    behavior: HitTestBehavior.opaque,
                    onTap: onOpenClub,
                    child: Row(
                      children: [
                        ClubAvatar(imageUrl: club.imageUrl, size: 20),
                        const SizedBox(width: 6),
                        Expanded(
                          child: Text(club.name,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: GoogleFonts.figtree(
                                  fontSize: 12.5,
                                  fontWeight: FontWeight.w600,
                                  color: context.colors.accentDeep)),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(item.book.title,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: GoogleFonts.breeSerif(
                          fontSize: 18, height: 1.15, color: context.colors.ink)),
                  const SizedBox(height: 2),
                  Text(item.book.author,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: GoogleFonts.figtree(
                          fontSize: 13, color: context.colors.inkSoft)),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      Expanded(child: HomeProgressBar(item.mine.value)),
                      const SizedBox(width: 8),
                      Text('${(item.mine.value * 100).round()}%',
                          style: GoogleFonts.figtree(
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                              color: context.colors.ink)),
                    ],
                  ),
                  const SizedBox(height: 12),
                  MiniGradientButton(
                    label: started ? 'Continue reading' : 'Start reading',
                    width: double.infinity,
                    onTap: onRead,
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

/// One of my bookclubs: who is in it and where its book stands.
class HomeClubCard extends StatelessWidget {
  final HomeClub club;
  final Map<String, YearEndMember> people;
  final VoidCallback onTap;
  const HomeClubCard({
    super.key,
    required this.club,
    required this.people,
    required this.onTap,
  });

  String get _news {
    final now = club.current;
    if (now == null) {
      return club.canManage ? 'Pick the next book' : 'Between books';
    }
    if (now.finishedBy == 0) return 'Nobody has finished yet';
    if (now.finishedBy >= club.memberCount) return 'Everyone finished';
    return '${now.finishedBy} of ${club.memberCount} finished';
  }

  @override
  Widget build(BuildContext context) {
    final now = club.current;
    final faces = [
      for (final id in club.faceIds)
        if (people[id] != null) people[id]!,
    ];
    final grey =
        GoogleFonts.figtree(fontSize: 12.5, color: context.colors.textHint);
    final book = now ?? club.finished.firstOrNull;

    return Semantics(
      button: true,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: context.colors.card,
            borderRadius: BorderRadius.circular(18),
            border: Border.all(
                color:
                    context.pick(context.colors.fieldBorder, context.colors.divider),
                width: 1.2),
          ),
          child: Column(
            children: [
              Row(
                children: [
                  ClubAvatar(imageUrl: club.imageUrl, size: 44),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(club.name,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: GoogleFonts.breeSerif(
                                fontSize: 16.5, color: context.colors.text)),
                        const SizedBox(height: 2),
                        Text(
                          [
                            membersLabel(club.memberCount),
                            if (club.finished.isNotEmpty)
                              '${club.finished.length} '
                                  '${club.finished.length == 1 ? 'book' : 'books'} read',
                          ].join(' · '),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: grey,
                        ),
                      ],
                    ),
                  ),
                  if (faces.isNotEmpty) ...[
                    const SizedBox(width: 8),
                    AvatarPile(faces, size: 26, ring: context.colors.card),
                  ],
                ],
              ),
              const SizedBox(height: 12),
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: context.pick(
                      context.colors.paleFill, context.colors.softFill),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Row(
                  children: [
                    if (book != null) ...[
                      _Cover(book.book, width: 34),
                      const SizedBox(width: 12),
                    ],
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                              now != null
                                  ? 'Reading now'
                                  : book != null
                                      ? 'Last read'
                                      : 'No book yet',
                              style: grey),
                          if (book != null)
                            Text(book.book.title,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: GoogleFonts.breeSerif(
                                    fontSize: 14, color: context.colors.text)),
                          Text(_news,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: GoogleFonts.figtree(
                                  fontSize: 12.5,
                                  fontWeight: FontWeight.w600,
                                  color: context.colors.accent)),
                        ],
                      ),
                    ),
                    Icon(Icons.chevron_right_rounded,
                        color: context.colors.textFaint),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// The books my clubs finished, in a row. A tick means I finished it too.
class FinishedShelf extends StatelessWidget {
  final List<(HomeClub, HomeClubBook)> books;
  final void Function(HomeClub, HomeClubBook) onOpen;
  const FinishedShelf({super.key, required this.books, required this.onOpen});

  static const _width = 98.0;

  @override
  Widget build(BuildContext context) => SizedBox(
        // the cover, then two lines of text
        height: _width * 1.5 + 10 + MediaQuery.textScalerOf(context).scale(38),
        child: ListView.separated(
          scrollDirection: Axis.horizontal,
          padding: const EdgeInsets.symmetric(horizontal: kHomeSide),
          itemCount: books.length,
          separatorBuilder: (_, __) => const SizedBox(width: 12),
          itemBuilder: (_, i) {
            final (club, item) = books[i];
            final read = item.mine.status == ReadingStatus.finished;
            return Semantics(
              button: true,
              label: read ? 'You finished this book' : null,
              child: GestureDetector(
                onTap: () => onOpen(club, item),
                child: SizedBox(
                  width: _width,
                  child: Column(
                    children: [
                      Stack(
                        children: [
                          _Cover(item.book, width: _width),
                          if (read)
                            const Positioned(
                              top: 6,
                              right: 6,
                              child: CircleAvatar(
                                radius: 10,
                                backgroundColor: Color(0xFFE74265),
                                child: Icon(Icons.check_rounded,
                                    size: 14, color: Colors.white),
                              ),
                            ),
                        ],
                      ),
                      const SizedBox(height: 7),
                      Text(item.book.title,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: GoogleFonts.breeSerif(
                              fontSize: 13, color: context.colors.text)),
                      Text(club.name,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: GoogleFonts.figtree(
                              fontSize: 11.5, color: context.colors.textHint)),
                    ],
                  ),
                ),
              ),
            );
          },
        ),
      );
}
