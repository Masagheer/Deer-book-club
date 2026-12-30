import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import 'package:deer_bookclub_app/models/book.dart';
import 'package:deer_bookclub_app/screens/bookclub/completion/past_book_cover.dart';
import 'package:deer_bookclub_app/services/format_date.dart';
import 'package:deer_bookclub_app/widgets/buttons/animated_gradient_button.dart';
import 'package:deer_bookclub_app/widgets/club_page/club_members_tab.dart';
import 'package:deer_bookclub_app/widgets/theme/brand_colors.dart';

/// The book the club is reading: cover, title, how far I am, and the button
/// that opens it.
class CurrentBookHero extends StatelessWidget {
  final Book book;
  final double progress; // mine, 0 to 1
  final VoidCallback onRead;
  const CurrentBookHero({
    super.key,
    required this.book,
    required this.progress,
    required this.onRead,
  });

  @override
  Widget build(BuildContext context) {
    final chapters = book.chapterCount;
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: kBlushSoft,
        borderRadius: BorderRadius.circular(22),
      ),
      child: Column(
        children: [
          Row(
            children: [
              GestureDetector(
                onTap: onRead,
                child: Container(
                  width: 108,
                  height: 162,
                  clipBehavior: Clip.antiAlias,
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(10),
                    boxShadow: [
                      BoxShadow(
                        color: kInk.withValues(alpha: 0.22),
                        blurRadius: 18,
                        offset: const Offset(0, 8),
                      ),
                    ],
                  ),
                  child: PastBookCover(book),
                ),
              ),
              const SizedBox(width: 18),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(book.title,
                        maxLines: 3,
                        overflow: TextOverflow.ellipsis,
                        style: GoogleFonts.breeSerif(
                            fontSize: 22, height: 1.15, color: kInk)),
                    const SizedBox(height: 4),
                    Text(book.author,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style:
                            GoogleFonts.figtree(fontSize: 14, color: kInkSoft)),
                    const SizedBox(height: 10),
                    if (chapters != null)
                      Text(chapters == 1 ? '1 chapter' : '$chapters chapters',
                          style: GoogleFonts.figtree(
                              fontSize: 13, color: kInkSoft)),
                    if (book.startedAt != null)
                      Text('Started ${formatDate(book.startedAt)}',
                          style: GoogleFonts.figtree(
                              fontSize: 13, color: kInkSoft)),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 18),
          Row(
            children: [
              Expanded(child: ReadingBar(progress, track: Colors.white)),
              const SizedBox(width: 12),
              Text('${(progress * 100).round()}%',
                  style: GoogleFonts.figtree(
                      fontSize: 13.5, fontWeight: FontWeight.w600)),
            ],
          ),
          const SizedBox(height: 14),
          AnimatedGradientButton(
            label: progress <= 0
                ? 'Start reading'
                : progress >= 1
                    ? 'Open the book'
                    : 'Continue reading',
            onPressed: onRead,
          ),
          const SizedBox(height: 12),
          Text(
            'Progress can\'t be undone. If you skip ahead, that part counts as read and its comments will unlock.',
            textAlign: TextAlign.center,
            style:
                GoogleFonts.figtree(fontSize: 12, height: 1.35, color: kInkSoft),
          ),
        ],
      ),
    );
  }
}

/// Shown while the club has no book. Owner and admins can upload one.
class NoCurrentBook extends StatelessWidget {
  final bool uploading;
  final String? lastFinished; // title of the book the club just finished
  final VoidCallback? onUpload; // null for members
  const NoCurrentBook(
      {super.key, required this.uploading, this.lastFinished, this.onUpload});

  @override
  Widget build(BuildContext context) {
    final upload = onUpload;
    return Padding(
      padding: const EdgeInsets.fromLTRB(40, 34, 40, 30),
      child: Column(
        children: [
          GestureDetector(
            onTap: uploading ? null : upload,
            child: Container(
              width: 112,
              height: 168,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: kBlush,
                borderRadius: BorderRadius.circular(10),
              ),
              child: uploading
                  ? const CircularProgressIndicator(color: Colors.white)
                  : Image.asset('assets/book_icon.png', width: 50, height: 50),
            ),
          ),
          const SizedBox(height: 18),
          Text(
            lastFinished != null
                ? 'You finished $lastFinished!'
                : 'No book selected',
            textAlign: TextAlign.center,
            style: GoogleFonts.breeSerif(fontSize: 19),
          ),
          const SizedBox(height: 4),
          Text(
            uploading
                ? 'Uploading the book...'
                : upload != null
                    ? 'Pick what the club reads next. It has to be an EPUB file.'
                    : 'An admin will choose the next book.',
            textAlign: TextAlign.center,
            style: GoogleFonts.figtree(
                fontSize: 14, height: 1.4, color: kHintGrey),
          ),
          if (upload != null && !uploading) ...[
            const SizedBox(height: 18),
            AnimatedGradientButton(label: 'Upload a book', onPressed: upload),
          ],
        ],
      ),
    );
  }
}
