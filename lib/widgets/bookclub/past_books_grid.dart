import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:deer_bookclub_app/screens/bookclub/completion/book_completion_service.dart';
import 'package:deer_bookclub_app/services/image_cache.dart';
import 'package:deer_bookclub_app/widgets/theme/app_colors.dart';

/// "Add a book" followed by the books a club has read, three in a row. Used in
/// onboarding and in the club's settings.
class PastBooksGrid extends StatelessWidget {
  final List<PastBook> books;
  final VoidCallback onAdd;
  final ValueChanged<PastBook>? onOpen;
  const PastBooksGrid(
      {super.key, required this.books, required this.onAdd, this.onOpen});

  Widget _cover(PastBook b, double width) {
    final url = b.book.coverUrl ?? '';
    Widget fallback() =>
        Image.asset('assets/bookplaceholder.png', fit: BoxFit.cover);
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: onOpen == null ? null : () => onOpen!(b),
      child: SizedBox(
        width: width,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            ClipRRect(
              borderRadius: BorderRadius.circular(8),
              child: SizedBox(
                width: width,
                height: width * 1.5,
                child: url.isEmpty
                    ? fallback()
                    : Image(
                        image: netImage(url),
                        fit: BoxFit.cover,
                        errorBuilder: (_, __, ___) => fallback()),
              ),
            ),
            const SizedBox(height: 6),
            Text(b.book.title,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: GoogleFonts.figtree(fontSize: 12.5, height: 1.25)),
          ],
        ),
      ),
    );
  }

  Widget _addTile(BuildContext context, double width) => GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onAdd,
        child: Container(
          width: width,
          height: width * 1.5,
          decoration: BoxDecoration(
            color: context.colors.pinkTint,
            borderRadius: BorderRadius.circular(8),
            border: Border.all(color: context.colors.pinkTintBorder, width: 1.2),
          ),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(Icons.add_rounded, color: context.colors.accent, size: 28),
              const SizedBox(height: 4),
              Text('Add a book',
                  style: GoogleFonts.figtree(
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                      color: context.colors.accent)),
            ],
          ),
        ),
      );

  @override
  Widget build(BuildContext context) => LayoutBuilder(
        builder: (context, c) {
          final w = (c.maxWidth - 28) / 3;
          return Wrap(
            spacing: 14,
            runSpacing: 16,
            children: [_addTile(context, w), for (final b in books) _cover(b, w)],
          );
        },
      );
}
