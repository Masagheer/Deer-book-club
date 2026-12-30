import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import 'package:deer_bookclub_app/models/profile_models.dart';
import 'package:deer_bookclub_app/services/image_cache.dart';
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

/// Bookclub: picture edge to edge with the name on a soft shade.
class ClubTile extends StatelessWidget {
  final ProfileClub club;
  final VoidCallback onTap;
  const ClubTile({super.key, required this.club, required this.onTap});

  Widget _asset() =>
      Image.asset('assets/default_bookclub.png', fit: BoxFit.cover);

  @override
  Widget build(BuildContext context) {
    final url = club.imageUrl;
    return GestureDetector(
      onTap: onTap,
      child: Stack(
        fit: StackFit.expand,
        children: [
          (url == null || url.isEmpty)
              ? _asset()
              : _fadeImage(context, url, fallback: _asset),
          const Positioned(left: 0, right: 0, bottom: 0, height: 56, child: _bottomShade),
          Positioned(
            left: 8,
            right: 8,
            bottom: 7,
            child: Text(
              club.name,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: GoogleFonts.breeSerif(
                  fontSize: 12.5, height: 1.1, color: Colors.white),
            ),
          ),
        ],
      ),
    );
  }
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
