import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import 'package:deer_bookclub_app/models/book.dart';
import 'package:deer_bookclub_app/screens/bookclub/completion/past_book_cover.dart';
import 'package:deer_bookclub_app/screens/epub/epub_reader_page.dart';
import 'package:deer_bookclub_app/services/format_date.dart';
import 'package:deer_bookclub_app/widgets/headers/go_back_header_tab.dart';

import 'saved_copy_service.dart';
import 'package:deer_bookclub_app/widgets/theme/app_colors.dart';

/// Every finished book saved on this phone, with the space it takes. Also the
/// only way back to a copy after leaving its bookclub, or once it is deleted.
class SavedBooksPage extends StatefulWidget {
  const SavedBooksPage({super.key});

  @override
  State<SavedBooksPage> createState() => _SavedBooksPageState();
}

class _SavedBooksPageState extends State<SavedBooksPage> {

  List<SavedBookInfo>? _books;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final books = await SavedCopyService.listSaved();
    if (mounted) setState(() => _books = books);
  }

  Book _book(SavedBookInfo b) => Book(
    path: '',
    title: b.title,
    author: b.author,
    id: b.id,
    coverPath: b.coverPath,
  );

  Future<void> _delete(SavedBookInfo b) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text('Delete your copy of ${b.title}?'),
        content: const Text(
          'The book and its comments are removed from this phone. If the '
          'shared copy is gone too, you can only get the comments back from '
          'another member.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: Text('Delete', style: TextStyle(color: context.colors.accent)),
          ),
        ],
      ),
    );
    if (ok != true) return;
    await SavedCopyService.delete(b.id);
    await _load();
  }

  Widget _tile(SavedBookInfo b) => InkWell(
    onTap: () => Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => EpubReaderPage(book: _book(b), savedCopy: true),
      ),
    ),
    child: Padding(
      padding: const EdgeInsets.symmetric(vertical: 10),
      child: Row(
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(8),
            child: SizedBox(
              width: 52,
              height: 78,
              child: PastBookCover(_book(b)),
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  b.title,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: GoogleFonts.breeSerif(fontSize: 15),
                ),
                Text(
                  b.author,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: GoogleFonts.figtree(fontSize: 12, color: context.colors.textFaint),
                ),
                const SizedBox(height: 4),
                Text(
                  '${SavedCopyService.size(b.bytes)}  •  '
                  'Saved ${formatDate(b.savedAt.toIso8601String())}',
                  style: GoogleFonts.figtree(fontSize: 12),
                ),
              ],
            ),
          ),
          IconButton(
            tooltip: 'Delete from this phone',
            onPressed: () => _delete(b),
            icon: Icon(Icons.delete_outline_rounded, color: context.colors.accent),
          ),
        ],
      ),
    ),
  );

  @override
  Widget build(BuildContext context) {
    final books = _books;
    return Scaffold(
      backgroundColor: context.colors.page,
      body: Stack(
        children: [
          SafeArea(
            child: books == null
                ? Center(child: CircularProgressIndicator(color: context.colors.accent))
                : ListView(
                    padding: const EdgeInsets.fromLTRB(24, 112, 24, 40),
                    children: [
                      Text(
                        books.isEmpty
                            ? 'When your bookclub finishes a book, save a copy '
                                  'and it will be here with all its comments.'
                            : 'Finished books on this phone, with all their '
                                  'comments. They open without internet.',
                        style: GoogleFonts.figtree(fontSize: 13, height: 1.4),
                      ),
                      const SizedBox(height: 12),
                      for (final b in books) _tile(b),
                    ],
                  ),
          ),
          GoBackHeaderTab(
            pageName: 'Saved Books',
            goBackLabel: 'Go Back',
            onPressed: () => Navigator.pop(context),
          ),
        ],
      ),
    );
  }
}
