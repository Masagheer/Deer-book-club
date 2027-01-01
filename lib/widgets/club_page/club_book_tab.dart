import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import 'package:deer_bookclub_app/models/book.dart';
import 'package:deer_bookclub_app/models/book_progress.dart';
import 'package:deer_bookclub_app/models/club_member.dart';
import 'package:deer_bookclub_app/screens/bookclub/completion/book_completion_service.dart';
import 'package:deer_bookclub_app/screens/bookclub/completion/past_book_cover.dart';
import 'package:deer_bookclub_app/services/format_date.dart';
import 'package:deer_bookclub_app/widgets/buttons/gradient_button.dart';
import 'package:deer_bookclub_app/widgets/club_page/audiobook_row.dart';
import 'package:deer_bookclub_app/widgets/cards/continue_reading_card.dart';
import 'package:deer_bookclub_app/widgets/tiles/stat_item.dart';
import 'package:deer_bookclub_app/widgets/avatars/user_avatar.dart';
import 'package:deer_bookclub_app/widgets/theme/app_colors.dart';

/// The big cover, with something in one of its corners.
class BookCoverFrame extends StatelessWidget {
  final Widget child;
  final Positioned corner;
  const BookCoverFrame({super.key, required this.child, required this.corner});

  @override
  Widget build(BuildContext context) => SizedBox(
        width: 180,
        height: 270,
        child: Stack(
          fit: StackFit.expand,
          children: [
            ClipRRect(borderRadius: BorderRadius.circular(12), child: child),
            corner,
          ],
        ),
      );
}

/// The book the club is reading: cover, title, numbers and my progress.
class CurrentBookView extends StatelessWidget {
  final Book book;
  final ClubMember? me;
  final BookProgress mine;
  final VoidCallback onRead;
  final VoidCallback? onHold; // null for members
  const CurrentBookView({
    super.key,
    required this.book,
    required this.me,
    required this.mine,
    required this.onRead,
    this.onHold,
  });

  Widget _readPill(BuildContext context) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
        decoration: BoxDecoration(
          color: context.colors.brand,
          borderRadius: BorderRadius.circular(20),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.menu_book_rounded, color: Colors.white, size: 15),
            const SizedBox(width: 5),
            Text('Read',
                style: GoogleFonts.figtree(
                    color: Colors.white,
                    fontSize: 12,
                    fontWeight: FontWeight.w600)),
          ],
        ),
      );

  @override
  Widget build(BuildContext context) {
    final chapters = book.chapterCount;
    final pages = book.pageCount;
    final numbers = [
      if (chapters != null)
        StatItem(
          icon: 'assets/svgs/chapter-icon.svg',
          number: '$chapters',
          label: 'Chapters',
        ),
      if (pages != null)
        StatItem(
          icon: 'assets/svgs/pages-icon.svg',
          number: '$pages',
          label: 'Pages',
        ),
      if (book.startedAt != null)
        StatItem(number: formatDate(book.startedAt), label: 'Started'),
    ];
    final small =
        GoogleFonts.figtree(fontSize: 12, height: 1.35, color: context.colors.textHint);

    return Column(
      children: [
        Semantics(
          button: true,
          label: 'Read ${book.title}',
          child: GestureDetector(
            onTap: onRead,
            onLongPress: onHold,
            child: BookCoverFrame(
              corner: Positioned(right: 10, bottom: 10, child: _readPill(context)),
              child: PastBookCover(book),
            ),
          ),
        ),
        const SizedBox(height: 16),
        Text(book.title,
            textAlign: TextAlign.center,
            style: GoogleFonts.breeSerif(fontSize: 21, height: 1.2)),
        const SizedBox(height: 3),
        Text(book.author,
            textAlign: TextAlign.center,
            style: GoogleFonts.figtree(fontSize: 14, color: context.colors.textHint)),
        const SizedBox(height: 20),
        FittedBox(
          fit: BoxFit.scaleDown,
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              for (final (i, n) in numbers.indexed) ...[
                if (i > 0) const SizedBox(width: 36),
                n,
              ],
            ],
          ),
        ),
        if (book.audiobookUrl case final url?) ...[
          const SizedBox(height: 8),
          AudiobookRow(url),
          const SizedBox(height: 18),
        ] else
          const SizedBox(height: 24),
        if (me case final me?) ...[
          GestureDetector(
            onTap: onRead,
            child: ContinueReadingCard(
              username: me.username,
              avatarImage: AvatarRef.displayValue(me.avatarUrl) ??
                  'assets/pfp.png',
              progress: mine.value,
              label: switch (mine.status) {
                ReadingStatus.finished => 'Read Again',
                ReadingStatus.notStarted => 'Start Reading',
                _ => 'Continue Reading',
              },
            ),
          ),
          const SizedBox(height: 14),
        ],
        Text(
          switch (mine.status) {
            ReadingStatus.dnf =>
              'You marked this book as DNF. Reading further cancels that.',
            ReadingStatus.finished => 'You finished this book.',
            _ =>
              'Progress can\'t be undone. If you skip ahead, that part counts as read and its comments will unlock.',
          },
          textAlign: TextAlign.center,
          style: small,
        ),
      ],
    );
  }
}

/// Under the current book when members read their own copies: is mine here?
class OwnCopyRow extends StatelessWidget {
  final bool added;
  final bool needed; // can't read without it
  final VoidCallback onTap;
  const OwnCopyRow({
    super.key,
    required this.added,
    required this.needed,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) => InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 12),
          child: Row(
            children: [
              Icon(
                added
                    ? Icons.check_circle_outline_rounded
                    : Icons.upload_file_rounded,
                size: 24,
                color: context.colors.accent,
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(added || !needed ? 'Your copy' : 'Add your copy',
                        style: GoogleFonts.breeSerif(fontSize: 15.5)),
                    const SizedBox(height: 2),
                    Text(
                      added
                          ? 'You\'re reading your own EPUB. Replace or remove it here.'
                          : needed
                              ? 'Everyone reads their own EPUB. See where to get the book.'
                              : 'You\'re reading the file you added. Members add their own.',
                      style: GoogleFonts.figtree(
                          fontSize: 13,
                          height: 1.35,
                          color: context.colors.textHint),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Icon(Icons.chevron_right_rounded, color: context.colors.inkLine),
            ],
          ),
        ),
      );
}

/// Shown while the club has no book. Owner and admins can upload one.
class NoCurrentBook extends StatelessWidget {
  final bool uploading;
  final PastBook? last; // the book the club just finished or dropped
  final VoidCallback? onUpload; // null for members
  const NoCurrentBook(
      {super.key, required this.uploading, this.last, this.onUpload});

  /// "You" only for someone who read it to the end: the club can finish a book
  /// that this member marked as DNF or was still reading.
  static String _ending(PastBook last) {
    final title = last.book.title;
    if (last.dropped) return 'Your bookclub dropped $title';
    return last.mine == ReadingStatus.finished
        ? 'You finished $title!'
        : 'Your bookclub finished $title';
  }

  @override
  Widget build(BuildContext context) {
    final upload = onUpload;
    final last = this.last;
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
                color: context.colors.blush,
                borderRadius: BorderRadius.circular(10),
              ),
              child: uploading
                  ? const CircularProgressIndicator(color: Colors.white)
                  : Image.asset('assets/book_icon.png', width: 50, height: 50),
            ),
          ),
          const SizedBox(height: 18),
          Text(
            last == null ? 'No book selected' : _ending(last),
            textAlign: TextAlign.center,
            style: GoogleFonts.breeSerif(fontSize: 19),
          ),
          if (last?.mine == ReadingStatus.dnf) ...[
            const SizedBox(height: 4),
            Text(
              'You marked it as DNF.',
              textAlign: TextAlign.center,
              style: GoogleFonts.figtree(
                  fontSize: 14, height: 1.4, color: context.colors.textHint),
            ),
          ],
          const SizedBox(height: 4),
          Text(
            uploading
                ? 'Uploading the book...'
                : upload != null
                    ? 'Pick what the club reads next. It can be an EPUB or a PDF.'
                    : 'An admin will choose the next book.',
            textAlign: TextAlign.center,
            style: GoogleFonts.figtree(
                fontSize: 14, height: 1.4, color: context.colors.textHint),
          ),
          if (upload != null && !uploading) ...[
            const SizedBox(height: 18),
            GradientButton(label: 'Upload a book', onPressed: upload),
          ],
        ],
      ),
    );
  }
}
