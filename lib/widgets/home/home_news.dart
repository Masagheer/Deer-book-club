import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import 'package:deer_bookclub_app/models/book.dart';
import 'package:deer_bookclub_app/models/home_club.dart';
import 'package:deer_bookclub_app/models/year_end.dart';
import 'package:deer_bookclub_app/screens/bookclub/completion/past_book_cover.dart';
import 'package:deer_bookclub_app/services/home_news_service.dart';
import 'package:deer_bookclub_app/widgets/animations/press_scale.dart';
import 'package:deer_bookclub_app/widgets/avatars/club_avatar.dart';
import 'package:deer_bookclub_app/widgets/avatars/user_avatar.dart';
import 'package:deer_bookclub_app/widgets/home/home_section.dart';
import 'package:deer_bookclub_app/widgets/theme/app_colors.dart';
import 'package:deer_bookclub_app/widgets/year_end/year_end_card.dart';

/// "New in your bookclubs": year-end votes, what members did this week, and
/// clubs of mine that need a next book. Takes no room when nothing is new.
class HomeNews extends StatelessWidget {
  final List<HomeClub> clubs;
  final HomeNewsData data;
  final void Function(YearEndRound round) onOpenRound;
  final void Function(HomeClub club) onOpenClub;
  final void Function(HomeClub club, HomeClubBook item) onOpenBook;
  const HomeNews({
    super.key,
    required this.clubs,
    required this.data,
    required this.onOpenRound,
    required this.onOpenClub,
    required this.onOpenBook,
  });

  static const _mostActivity = 4;
  static const _mostPicks = 2;

  /// 5m, 2h or 3d
  static String _ago(DateTime at) {
    final d = DateTime.now().difference(at);
    if (d.inMinutes < 1) return 'now';
    if (d.inHours < 1) return '${d.inMinutes}m';
    if (d.inDays < 1) return '${d.inHours}h';
    return '${d.inDays}d';
  }

  static Widget _cover(Book book) => ClipRRect(
        borderRadius: BorderRadius.circular(6),
        child: SizedBox(width: 40, height: 58, child: PastBookCover(book)),
      );

  @override
  Widget build(BuildContext context) {
    final rows = [
      for (final r in data.rounds)
        _NewsRow(
          picture: _cover(Book(
            path: '',
            title: r.books.first.title,
            author: r.books.first.author,
            coverUrl: r.books.first.coverUrl,
          )),
          title: yearEndText(r).title,
          club: r.clubName,
          action: yearEndText(r).short,
          onTap: () => onOpenRound(r),
        ),
      for (final a in data.activity.take(_mostActivity))
        _NewsRow(
          picture: a.who == null
              ? _cover(a.item.book)
              : UserAvatar(avatarUrl: a.who!.avatar, size: 40),
          title: a.title,
          club: a.club.name,
          time: _ago(a.at),
          onTap: () => a.who == null
              ? onOpenBook(a.club, a.item)
              : onOpenClub(a.club),
        ),
      for (final c in clubs
          .where((c) => c.canManage && c.current == null)
          .take(_mostPicks))
        _NewsRow(
          picture: ClubAvatar(imageUrl: c.imageUrl, size: 40),
          title: 'Pick the next book',
          club: c.name,
          action: 'Choose',
          onTap: () => onOpenClub(c),
        ),
    ];
    if (rows.isEmpty) return const SizedBox.shrink();
    return HomeSection(
      title: 'New in your bookclubs',
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: kHomeSide),
        child: Column(
          children: [
            for (final (i, r) in rows.indexed) ...[
              if (i > 0)
                Divider(height: 1, thickness: 1, color: context.colors.divider),
              r,
            ],
          ],
        ),
      ),
    );
  }
}

class _NewsRow extends StatelessWidget {
  final Widget picture;
  final String title;
  final String club;
  final String? time;
  final String? action;
  final VoidCallback onTap;
  const _NewsRow({
    required this.picture,
    required this.title,
    required this.club,
    required this.onTap,
    this.time,
    this.action,
  });

  @override
  Widget build(BuildContext context) {
    final grey =
        GoogleFonts.figtree(fontSize: 12.5, color: context.colors.textHint);
    return PressScale(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 11),
        child: Row(
          children: [
            picture,
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: GoogleFonts.breeSerif(
                          fontSize: 15,
                          height: 1.25,
                          color: context.colors.text)),
                  const SizedBox(height: 2),
                  Text(club,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: grey),
                ],
              ),
            ),
            const SizedBox(width: 12),
            if (action != null)
              Text(action!,
                  style: GoogleFonts.figtree(
                      fontSize: 13.5,
                      fontWeight: FontWeight.w600,
                      color: context.colors.accent))
            else if (time != null)
              Text(time!, style: grey),
          ],
        ),
      ),
    );
  }
}
