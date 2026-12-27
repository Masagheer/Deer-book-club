import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import 'package:deer_bookclub_app/models/year_end.dart';
import 'package:deer_bookclub_app/widgets/theme/brand_colors.dart';
import 'package:deer_bookclub_app/services/image_cache.dart';

/// A book's cover, or a plain coloured one with its title when it has none.
class BookCover extends StatelessWidget {
  final YearEndBook book;
  final double width;
  static const ratio = 1.55; // height / width, as in Figma

  const BookCover(this.book, {super.key, this.width = 102});

  static const _plain = [
    Color(0xFFDDD3F2),
    Color(0xFFBFE3CB),
    Color(0xFFC9DEF2),
    Color(0xFFFBD9B5),
  ];

  /// Null when there is no picture. Bundled ones are for the sample recap.
  static ImageProvider? image(YearEndBook b) {
    final url = b.coverUrl ?? '';
    if (url.startsWith('http')) return netImage(url, width: kCoverWidth);
    if (url.startsWith('assets/')) return AssetImage(url);
    return null;
  }

  Widget _noCover() => Container(
    color: _plain[book.title.codeUnits.fold(0, (a, c) => a + c) % 4],
    padding: EdgeInsets.all(width * 0.1),
    alignment: Alignment.center,
    child: Text(
      book.title,
      textAlign: TextAlign.center,
      maxLines: 5,
      overflow: TextOverflow.ellipsis,
      style: GoogleFonts.breeSerif(
        fontSize: math.max(6, width * 0.13),
        height: 1.15,
        color: kInk,
      ),
    ),
  );

  @override
  Widget build(BuildContext context) {
    final picture = image(book);
    return Container(
      width: width,
      height: width * ratio,
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(math.max(4, width * 0.055)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.18),
            blurRadius: width * 0.1,
            offset: Offset(0, width * 0.045),
          ),
        ],
      ),
      child: picture == null
          ? _noCover()
          : Image(
              image: picture,
              fit: BoxFit.cover,
              gaplessPlayback: true,
              errorBuilder: (_, __, ___) => _noCover(),
            ),
    );
  }
}

/// Up to three covers held like a hand of cards. They spread open, then sway
/// a little.
class CoverFan extends StatefulWidget {
  final List<YearEndBook> books;
  final double coverWidth;
  const CoverFan(this.books, {super.key, this.coverWidth = 58});

  @override
  State<CoverFan> createState() => _CoverFanState();
}

class _CoverFanState extends State<CoverFan> with TickerProviderStateMixin {
  late final _open = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 900),
  )..forward();
  late final _sway = AnimationController(
    vsync: this,
    duration: const Duration(seconds: 5),
  );

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    MediaQuery.disableAnimationsOf(context) ? _sway.stop() : _sway.repeat();
  }

  @override
  void dispose() {
    _open.dispose();
    _sway.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final books = widget.books.take(3).toList();
    final w = widget.coverWidth, h = w * BookCover.ratio;
    final middle = (books.length - 1) / 2;
    // the middle cover is on top
    final order = [for (var i = 0; i < books.length; i++) i]
      ..sort((a, b) => (b - middle).abs().compareTo((a - middle).abs()));

    return SizedBox(
      width: books.length < 2 ? w * 1.25 : w * 2.05,
      height: h * 1.22,
      child: AnimatedBuilder(
        animation: Listenable.merge([_open, _sway]),
        builder: (context, _) {
          final open = Curves.easeOutBack.transform(_open.value);
          return Stack(
            alignment: Alignment.center,
            children: [
              for (final i in order)
                () {
                  final off = i - middle;
                  final sway = math.sin(2 * math.pi * (_sway.value + i * 0.23));
                  return Transform.translate(
                    offset: Offset(
                      off * w * 0.46 * open,
                      off.abs() * w * 0.09 + sway * w * 0.025,
                    ),
                    child: Transform.rotate(
                      angle: off * 0.2 * open + sway * 0.022,
                      child: BookCover(books[i], width: w),
                    ),
                  );
                }(),
            ],
          );
        },
      ),
    );
  }
}
