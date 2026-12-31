import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import 'package:deer_bookclub_app/models/profile_models.dart';
import 'package:deer_bookclub_app/services/image_cache.dart';
import 'package:deer_bookclub_app/widgets/avatars/club_avatar.dart';
import 'package:deer_bookclub_app/widgets/cards/club_result_card.dart'
    show membersLabel;
import 'package:deer_bookclub_app/widgets/theme/app_colors.dart';
import 'package:deer_bookclub_app/widgets/theme/brand_colors.dart';

/// Decoded at this width (about 3x the tile) so a long grid stays light on
/// memory and scrolls smoothly.
const int kTileDecodeWidth = 360;

const _palette = [
  Color(0xFFDCD0F0),
  Color(0xFFFBE3A2),
  Color(0xFFCADFF2),
  Color(0xFFF7C6CF),
  Color(0xFFD5E8D0),
];

/// Fades the picture in over a soft grey block, so tiles never pop.
Widget _fadeImage(BuildContext context, 
  String url, {
  required Widget Function() fallback,
}) {
  return Stack(
    fit: StackFit.expand,
    children: [
      ColoredBox(color: context.colors.softFill),
      Image(
        image: netImage(url, width: kTileDecodeWidth),
        fit: BoxFit.cover,
        gaplessPlayback: true,
        errorBuilder: (_, __, ___) => fallback(),
        frameBuilder: (context, child, frame, sync) => AnimatedOpacity(
          opacity: (frame == null && !sync) ? 0 : 1,
          duration: const Duration(milliseconds: 220),
          child: child,
        ),
      ),
    ],
  );
}

/// A book without a cover: a coloured block with its title.
class TitlePlaceholder extends StatelessWidget {
  final String title;
  const TitlePlaceholder(this.title, {super.key});

  @override
  Widget build(BuildContext context) {
    final color = _palette[title.hashCode.abs() % _palette.length];
    return Container(
      color: color,
      padding: const EdgeInsets.all(8),
      alignment: Alignment.center,
      child: Container(
        decoration: BoxDecoration(
          border: Border.all(color: Colors.black.withValues(alpha: 0.35)),
        ),
        padding: const EdgeInsets.all(6),
        alignment: Alignment.center,
        child: Text(
          title,
          maxLines: 5,
          overflow: TextOverflow.ellipsis,
          textAlign: TextAlign.center,
          // always dark: the cover behind it is a light color in both modes
          style: GoogleFonts.breeSerif(
              fontSize: 12.5, height: 1.15, color: kInk),
        ),
      ),
    );
  }
}

const _bottomShade = DecoratedBox(
  decoration: BoxDecoration(
    gradient: LinearGradient(
      begin: Alignment.topCenter,
      end: Alignment.bottomCenter,
      colors: [Color(0x00000000), Color(0x99000000)],
    ),
  ),
);

/// Read book: cover edge to edge, rating bottom-left (like a view count).
class BookCoverTile extends StatelessWidget {
  final ProfileBook book;
  final VoidCallback onTap;
  const BookCoverTile({super.key, required this.book, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final url = book.coverUrl;
    final rating = book.rating;
    return GestureDetector(
      onTap: onTap,
      child: Stack(
        fit: StackFit.expand,
        children: [
          (url == null || url.isEmpty)
              ? TitlePlaceholder(book.title)
              : _fadeImage(context, url, fallback: () => TitlePlaceholder(book.title)),
          if (rating != null) ...[
            const Positioned(left: 0, right: 0, bottom: 0, height: 44, child: _bottomShade),
            Positioned(
              left: 7,
              bottom: 6,
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(Icons.star_rounded, size: 14, color: Colors.white),
                  const SizedBox(width: 2),
                  Text(
                    rating.toStringAsFixed(rating % 1 == 0 ? 0 : 1),
                    style: GoogleFonts.figtree(
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                        color: Colors.white),
                  ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }
}

/// Bookclub: its round picture, name and members, and under them the book it is
/// reading with how far this person is.
class ClubCard extends StatelessWidget {
  final ProfileClub club;
  final bool isMe;
  final VoidCallback onTap;
  const ClubCard(
      {super.key, required this.club, required this.isMe, required this.onTap});

  String get _facts => [
        if (club.role == 'owner') 'Owner',
        if (club.role == 'admin') 'Admin',
        if (club.members != null) membersLabel(club.members!),
      ].join(' · ');

  @override
  Widget build(BuildContext context) {
    final shape = BorderRadius.circular(18);
    return Material(
      color: context.colors.card,
      shape: RoundedRectangleBorder(
        borderRadius: shape,
        side: BorderSide(color: context.colors.divider, width: 1.2),
      ),
      child: InkWell(
        borderRadius: shape,
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  ClubAvatar(imageUrl: club.imageUrl, size: 54),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(club.name,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: GoogleFonts.breeSerif(
                                fontSize: 18, color: context.colors.text)),
                        if (_facts.isNotEmpty) ...[
                          const SizedBox(height: 2),
                          Text(_facts,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: GoogleFonts.figtree(
                                  fontSize: 13,
                                  color: context.colors.textSoft)),
                        ],
                      ],
                    ),
                  ),
                  Icon(Icons.chevron_right_rounded,
                      color: context.colors.textHint),
                ],
              ),
              if (club.bookTitle != null) ...[
                const SizedBox(height: 12),
                _book(context),
              ],
            ],
          ),
        ),
      ),
    );
  }

  Widget _book(BuildContext context) {
    final title = club.bookTitle!;
    final url = club.bookCoverUrl ?? '';
    final progress = club.bookProgress;
    final small =
        GoogleFonts.figtree(fontSize: 12.5, color: context.colors.textSoft);
    return Container(
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: context.colors.pinkTint,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(5),
            child: SizedBox(
              width: 40,
              height: 60,
              child: url.isEmpty
                  ? const _PlainCover()
                  : _fadeImage(context, url, fallback: _PlainCover.new),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Reading now', style: small),
                const SizedBox(height: 1),
                Text(title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: GoogleFonts.figtree(
                        fontSize: 14.5,
                        fontWeight: FontWeight.w600,
                        color: context.colors.text)),
                const SizedBox(height: 6),
                if (club.bookFinished)
                  Text(isMe ? 'You finished it' : 'Finished it',
                      style: small.copyWith(
                          fontWeight: FontWeight.w600,
                          color: context.colors.success))
                else if (progress == null)
                  Text(isMe ? 'You stopped reading it' : 'Not reading it',
                      style: small)
                else if (progress == 0)
                  Text(isMe ? 'You haven\'t started yet' : 'Not started yet',
                      style: small)
                else
                  Row(
                    children: [
                      Expanded(
                        child: ClipRRect(
                          borderRadius: BorderRadius.circular(20),
                          child: LinearProgressIndicator(
                            value: progress,
                            minHeight: 5,
                            color: context.colors.accent,
                            backgroundColor: context.colors.track,
                          ),
                        ),
                      ),
                      const SizedBox(width: 10),
                      // never "0%" for someone who started, nor "100%" early
                      Text('${(progress * 100).round().clamp(1, 99)}%',
                          style: small),
                    ],
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// A cover too small to have its title written on it.
class _PlainCover extends StatelessWidget {
  const _PlainCover();

  @override
  Widget build(BuildContext context) => const ColoredBox(
        color: Color(0xFFDCD0F0),
        child: Icon(Icons.menu_book_rounded, size: 20, color: kInk),
      );
}

/// Book being read: cover with a progress bar and the club name.
class ReadingTile extends StatelessWidget {
  final ReadingBook book;
  final VoidCallback onTap;
  const ReadingTile({super.key, required this.book, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final url = book.coverUrl;
    return GestureDetector(
      onTap: onTap,
      child: Stack(
        fit: StackFit.expand,
        children: [
          (url == null || url.isEmpty)
              ? TitlePlaceholder(book.title)
              : _fadeImage(context, url, fallback: () => TitlePlaceholder(book.title)),
          const Positioned(left: 0, right: 0, bottom: 0, height: 62, child: _bottomShade),
          Positioned(
            left: 8,
            right: 8,
            bottom: 8,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  book.clubName,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: GoogleFonts.figtree(
                      fontSize: 10.5,
                      fontWeight: FontWeight.w600,
                      color: Colors.white),
                ),
                const SizedBox(height: 5),
                Stack(
                  children: [
                    Container(
                      height: 4,
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: 0.35),
                        borderRadius: BorderRadius.circular(20),
                      ),
                    ),
                    FractionallySizedBox(
                      widthFactor: book.progress,
                      child: Container(
                        height: 4,
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(20),
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// Grey block that pulses while the first load is running.
class SkeletonTile extends StatelessWidget {
  final Animation<double> pulse;
  const SkeletonTile({super.key, required this.pulse});

  @override
  Widget build(BuildContext context) {
    return FadeTransition(
      opacity: Tween<double>(begin: 0.45, end: 1).animate(pulse),
      child: ColoredBox(color: context.colors.softFill),
    );
  }
}

/// "Nothing here yet" for a tab.
class TabEmpty extends StatelessWidget {
  final IconData icon;
  final String text;
  const TabEmpty({super.key, required this.icon, required this.text});

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 40, vertical: 40),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 46, color: context.pick(const Color(0xFFC9CDD2), const Color(0xFF6A6A6A))),
            const SizedBox(height: 12),
            Text(
              text,
              textAlign: TextAlign.center,
              style: GoogleFonts.figtree(
                  fontSize: 14.5, height: 1.4, color: context.colors.textHint),
            ),
          ],
        ),
      ),
    );
  }
}
