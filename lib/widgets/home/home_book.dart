import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import 'package:deer_bookclub_app/models/book.dart';
import 'package:deer_bookclub_app/screens/bookclub/completion/past_book_cover.dart';
import 'package:deer_bookclub_app/widgets/animations/press_scale.dart';
import 'package:deer_bookclub_app/widgets/avatars/club_avatar.dart';
import 'package:deer_bookclub_app/widgets/theme/app_colors.dart';

/// How tall a row of covers is, with the two lines under them.
double homeRowHeight(BuildContext context, double coverWidth) =>
    homeCoverHeight(coverWidth) +
    12 +
    MediaQuery.textScalerOf(context).scale(40);

double homeCoverHeight(double width) => (width * 1.555).roundToDouble();

/// Title and author, centered under a cover.
class HomeBookText extends StatelessWidget {
  final String title;
  final String line;
  const HomeBookText(this.title, this.line, {super.key});

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      Text(
        title,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        textAlign: TextAlign.center,
        style: GoogleFonts.breeSerif(fontSize: 14, color: context.colors.text),
      ),
      const SizedBox(height: 1),
      Text(
        line,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        textAlign: TextAlign.center,
        style: GoogleFonts.figtree(
          fontSize: 12.5,
          color: context.colors.textHint,
        ),
      ),
    ],
  );
}

/// How far I am, in white on the bottom of a cover. The shade behind it keeps
/// it readable on light covers.
class CoverProgress extends StatelessWidget {
  final double value; // 0 to 1
  const CoverProgress(this.value, {super.key});

  @override
  Widget build(BuildContext context) => Semantics(
    label: '${(value * 100).round()}% read',
    child: Container(
      height: 60,
      alignment: Alignment.bottomCenter,
      padding: const EdgeInsets.all(12),
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Colors.transparent, Colors.black54],
        ),
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(20),
        child: LinearProgressIndicator(
          value: value,
          minHeight: 5,
          backgroundColor: Colors.white38,
          valueColor: const AlwaysStoppedAnimation(Colors.white),
        ),
      ),
    ),
  );
}

/// A book of one of my bookclubs as a plain cover.
class HomeBook extends StatelessWidget {
  final Book book;
  final double width;
  final double? progress;
  final bool showClub; // the club's round picture on the cover
  final String? clubImage;
  final bool finished; // I read it to the end
  final String? tag;
  final VoidCallback onTap;
  const HomeBook({
    super.key,
    required this.book,
    required this.width,
    required this.onTap,
    this.progress,
    this.showClub = false,
    this.clubImage,
    this.finished = false,
    this.tag,
  });

  @override
  Widget build(BuildContext context) => PressScale(
    onTap: onTap,
    child: SizedBox(
      width: width,
      child: Column(
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(12),
            child: SizedBox(
              width: width,
              height: homeCoverHeight(width),
              child: Stack(
                children: [
                  Positioned.fill(child: PastBookCover(book)),
                  if (progress != null)
                    Positioned(
                      left: 0,
                      right: 0,
                      bottom: 0,
                      child: CoverProgress(progress!),
                    ),
                  if (showClub)
                    Positioned(
                      top: 8,
                      right: 8,
                      child: Container(
                        padding: const EdgeInsets.all(2),
                        decoration: const BoxDecoration(
                          color: Colors.white,
                          shape: BoxShape.circle,
                        ),
                        child: ClubAvatar(imageUrl: clubImage, size: 24),
                      ),
                    ),
                  if (finished)
                    Positioned(
                      top: 7,
                      right: 7,
                      child: Semantics(
                        label: 'You finished this book',
                        child: CircleAvatar(
                          radius: 11,
                          backgroundColor: context.colors.brand,
                          child: const Icon(
                            Icons.check_rounded,
                            size: 15,
                            color: Colors.white,
                          ),
                        ),
                      ),
                    ),
                  if (tag != null)
                    Positioned(
                      left: 8,
                      right: 8,
                      bottom: 8,
                      // large text gets smaller instead of cut off
                      child: FittedBox(
                        fit: BoxFit.scaleDown,
                        alignment: Alignment.centerLeft,
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 9,
                            vertical: 4,
                          ),
                          decoration: BoxDecoration(
                            color: context.colors.brand,
                            borderRadius: BorderRadius.circular(20),
                          ),
                          child: Text(
                            tag!,
                            style: GoogleFonts.figtree(
                              fontSize: 11,
                              fontWeight: FontWeight.w600,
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
          const SizedBox(height: 8),
          HomeBookText(book.title, book.author),
        ],
      ),
    ),
  );
}

/// The last place in the row of books: add one of my own.
class AddBookTile extends StatelessWidget {
  final double width;
  final VoidCallback onTap;
  const AddBookTile({super.key, required this.width, required this.onTap});

  @override
  Widget build(BuildContext context) => PressScale(
    onTap: onTap,
    child: SizedBox(
      width: width,
      child: Column(
        children: [
          CustomPaint(
            foregroundPainter: _Dashes(context.colors.pinkTintBorder),
            child: Container(
              width: width,
              height: homeCoverHeight(width),
              decoration: BoxDecoration(
                color: context.colors.pinkTint,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Icon(
                Icons.add_rounded,
                size: 34,
                color: context.colors.accent,
              ),
            ),
          ),
          const SizedBox(height: 8),
          const HomeBookText('Add a book', 'EPUB or PDF'),
        ],
      ),
    ),
  );
}

class _Dashes extends CustomPainter {
  final Color color;
  const _Dashes(this.color);

  @override
  void paint(Canvas canvas, Size size) {
    final edge = Path()
      ..addRRect(
        RRect.fromRectAndRadius(
          (Offset.zero & size).deflate(.75),
          const Radius.circular(12),
        ),
      );
    final line = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.5
      ..color = color;
    for (final m in edge.computeMetrics()) {
      for (var at = 0.0; at < m.length; at += 9) {
        canvas.drawPath(m.extractPath(at, at + 5), line);
      }
    }
  }

  @override
  bool shouldRepaint(_Dashes old) => old.color != color;
}
