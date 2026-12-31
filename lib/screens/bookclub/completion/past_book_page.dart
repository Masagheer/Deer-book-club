import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import 'package:deer_bookclub_app/screens/epub/epub_reader_page.dart';
import 'package:deer_bookclub_app/screens/epub/reader/copies/epub_check.dart';
import 'package:deer_bookclub_app/screens/epub/reader/copies/own_copies.dart';
import 'package:deer_bookclub_app/screens/epub/reader/saved/save_copy_sheet.dart';
import 'package:deer_bookclub_app/screens/epub/reader/saved/saved_copy_service.dart';
import 'package:deer_bookclub_app/widgets/books/pick_book_file.dart';
import 'package:deer_bookclub_app/services/format_date.dart';
import 'package:deer_bookclub_app/services/open_profile.dart';
import 'package:deer_bookclub_app/widgets/headers/go_back_header_tab.dart';
import 'package:deer_bookclub_app/widgets/avatars/user_avatar.dart';

import 'book_completion_service.dart';
import 'rating_page.dart';
import 'past_book_cover.dart';
import 'past_book_stats.dart';
import 'past_books_cache.dart';
import 'package:deer_bookclub_app/widgets/theme/app_colors.dart';

class PastBookPage extends StatefulWidget {
  final PastBook past;
  final bool canManage;
  const PastBookPage({super.key, required this.past, this.canManage = false});

  @override
  State<PastBookPage> createState() => _PastBookPageState();
}

class _PastBookPageState extends State<PastBookPage> {

  List<MemberResult> _results = [];
  int? _mine; // my stars
  bool _saved = false;
  bool _withBook = false; // saving also keeps the club's file
  bool _checked = false; // looked for a saved copy on this phone
  bool _loading = true; // ratings and results, from the server
  bool _busy = false; // packing or opening a shared copy

  PastBook get past => widget.past;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      final id = past.book.id!;
      final club = past.book.bookclubId!;
      // first, and on its own: a saved copy opens without internet
      final saved = await SavedCopyService.isSaved(id);
      if (!mounted) return;
      setState(() {
        _saved = saved;
        _checked = true;
      });
      if (!saved && past.canSaveCopy) _checkFile(id);
      final (results, mine) = await (
        BookCompletionService.loadResults(id, club,
            imported: past.source == 'imported', closedAt: past.completedAt),
        BookCompletionService.myRating(id),
      ).wait;
      if (!mounted) return;
      setState(() {
        _results = results;
        _mine = mine;
        _loading = false;
      });
    } catch (e) {
      debugPrint('PAST BOOK ERROR: $e');
      if (!mounted) return;
      setState(() => _loading = false);
    }
  }

  Future<void> _checkFile(String id) async {
    try {
      final withBook = await SavedCopyService.savesBook(id);
      if (mounted) setState(() => _withBook = withBook);
    } catch (e) {
      debugPrint('CHECK FILE ERROR: $e'); // only changes the wording
    }
  }

  Future<void> _editRating() async {
    final me = BookCompletionService.myId;
    final finished = _results.any((r) => r.userId == me && r.outcome == 'finished');
    final ok = await showRatingPage(
      context,
      past.book,
      initialStars: _mine ?? 0,
      finished: finished,
      prompted: false,
    );
    if (ok) _load();
  }
  
  Future<void> _openCopy() async {
    if (past.source == 'imported') return;
    if (_saved) {
      await Navigator.push(
        context,
        MaterialPageRoute(
          builder: (_) => EpubReaderPage(book: past.book, savedCopy: true),
        ),
      );
      return;
    }
    if (past.canSaveCopy) {
      await showSaveCopySheet(context, past.book);
      if (mounted) _load();
      return;
    }
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
      content: Text(past.source == 'imported'
          ? 'This book was added without a file.'
          : 'The shared copy was deleted. A member who saved one can share its comments with you.'),
    ));
  }

  void _say(String text) => ScaffoldMessenger.of(context)
      .showSnackBar(SnackBar(content: Text(text)));

  Future<void> _shareCopy(BuildContext button) async {
    if (_busy) return;
    final box = button.findRenderObject() as RenderBox?;
    setState(() => _busy = true);
    try {
      await SavedCopyService.share(
        past.book.id!,
        past.book.title,
        // iPads need to know where the popover points
        origin: box == null ? null : box.localToGlobal(Offset.zero) & box.size,
      );
    } catch (e) {
      debugPrint('SHARE COPY ERROR: $e');
      if (mounted) _say('Could not share the copy.');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _receiveCopy() async {
    if (_busy) return;
    final picked = await FilePicker.pickFiles(type: FileType.any);
    final path = picked?.files.single.path;
    if (path == null || !mounted) return;
    setState(() => _busy = true);
    try {
      try {
        await SavedCopyService.receive(past.book.id!, path);
      } on NeedsOwnCopy {
        // the comments came without the book
        final epub = await _askForEpub();
        if (epub == null) return;
        await SavedCopyService.receive(past.book.id!, path, epubPath: epub);
      }
      if (!mounted) return;
      _say('Saved. It\'s on your phone now.');
      await _load();
    } catch (e) {
      debugPrint('RECEIVE COPY ERROR: $e');
      if (!mounted) return;
      _say(switch (e) {
        WrongCopyException(:final message) => message,
        EpubProblem(:final message) => message,
        _ => 'Could not open that file.',
      });
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<String?> _askForEpub() async {
    if (!mounted) return null;
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Now choose your book file'),
        content: const Text(
            'That file has the comments, but not the book. Pick your own EPUB '
            'or PDF of the same book to read them together.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: Text('Choose',
                style: TextStyle(color: context.colors.accent)),
          ),
        ],
      ),
    );
    return ok == true && mounted ? pickBookFile(context) : null;
  }

  Widget _stars(num value, double size) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        for (int i = 1; i <= 5; i++)
          Icon(
            i <= value.round() ? Icons.star_rounded : Icons.star_outline_rounded,
            size: size,
            color: context.colors.accent,
          ),
      ],
    );
  }

  Future<void> _remove() async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Remove this book?'),
        content: Text(past.source == 'imported'
            ? 'It will be removed from past books, along with its ratings.'
            : 'Its ratings, reading history and any comments will be deleted for everyone. This cannot be undone.'),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: const Text('Cancel')),
          TextButton(
              onPressed: () => Navigator.pop(ctx, true),
              child: Text('Remove',
                  style: TextStyle(color: context.colors.accent))),
        ],
      ),
    );
    if (ok != true) return;
    try {
      await BookCompletionService.removePastBook(past.book.id!);
      await PastBooksCache.remove(past.book.bookclubId!, past.book.id!);
      if (mounted) Navigator.pop(context);
    } catch (e) {
      debugPrint('REMOVE PAST BOOK ERROR: $e');
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Could not remove the book.')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final book = past.book;
    final rated = _results.where((r) => r.stars != null).toList();
    final avg = rated.isEmpty
        ? null
        : rated.fold<int>(0, (s, r) => s + r.stars!) / rated.length;

    return Scaffold(
      backgroundColor: context.colors.page,
      body: Stack(
        children: [
          SafeArea(
            child: RefreshIndicator(
                    onRefresh: _load,
                    child: SingleChildScrollView(
                      physics: const AlwaysScrollableScrollPhysics(),
                      padding: const EdgeInsets.fromLTRB(24, 90, 24, 60),
                      child: Column(
                        children: [
                          GestureDetector(
                            onTap: _openCopy,
                            child: Stack(
                              children: [
                                ClipRRect(
                                  borderRadius: BorderRadius.circular(12),
                                  child: SizedBox(
                                    width: 180,
                                    height: 270,
                                    child: PastBookCover(book),
                                  ),
                                ),
                                if (_saved || past.canSaveCopy)
                                  Positioned(
                                    right: 10,
                                    bottom: 10,
                                    child: Container(
                                      padding: const EdgeInsets.symmetric(
                                          horizontal: 10, vertical: 6),
                                      decoration: BoxDecoration(
                                        color: context.colors.brand,
                                        borderRadius: BorderRadius.circular(20),
                                      ),
                                      child: Text(
                                        _saved ? 'Open' : 'Save',
                                        style: const TextStyle(
                                            color: Colors.white,
                                            fontSize: 12,
                                            fontWeight: FontWeight.w600),
                                      ),
                                    ),
                                  ),
                              ],
                            ),
                          ),
                          const SizedBox(height: 16),
                          Text(book.title,
                              textAlign: TextAlign.center,
                              style: GoogleFonts.breeSerif(fontSize: 20)),
                          Text(book.author,
                              style: GoogleFonts.figtree(
                                  fontSize: 13, color: context.colors.textFaint)),
                          if (past.completedAt != null ||
                              past.startedOn != null) ...[
                            const SizedBox(height: 4),
                            Text(
                              [
                                if (past.startedOn != null)
                                  'Started ${formatDate(past.startedOn!.toIso8601String())}',
                                if (past.completedAt != null)
                                  '${past.dropped ? 'Dropped' : 'Finished'} ${formatDate(past.completedAt!.toIso8601String())}',
                              ].join('  •  '),
                              style: GoogleFonts.figtree(
                                  fontSize: 12, color: context.colors.textFaint),
                            ),
                          ],
                          const SizedBox(height: 16),

                          // club rating (a dropped book isn't rated)
                          if (past.dropped)
                            Text('Your bookclub didn\'t finish this one',
                                style: GoogleFonts.figtree(
                                    fontSize: 13, color: context.colors.textFaint))
                          else if (_loading)
                            const SizedBox.shrink()
                          else if (avg != null)
                            Row(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                _stars(avg, 22),
                                const SizedBox(width: 8),
                                Text(
                                  '${avg.toStringAsFixed(1)} (${rated.length})',
                                  style: GoogleFonts.figtree(fontSize: 13),
                                ),
                              ],
                            )
                          else
                            Text('No ratings yet',
                                style: GoogleFonts.figtree(
                                    fontSize: 13, color: context.colors.textFaint)),
                          const SizedBox(height: 10),

                          // my rating
                          if (!_loading && !past.dropped) Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Text('Your rating  ',
                                  style: GoogleFonts.figtree(fontSize: 13)),
                              if (_mine != null) _stars(_mine!, 18),
                              TextButton(
                                onPressed: _editRating,
                                child: Text(
                                  _mine == null ? 'Add rating' : 'Edit',
                                  style: GoogleFonts.figtree(
                                      color: context.colors.accent,
                                      fontWeight: FontWeight.w600),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 16),
                          if (past.source != 'imported') ...[
                            if (_checked) _copyBox(),
                            const SizedBox(height: 24),
                            PastBookStats(BookSummary.of(_results)),
                          ],
                          const SizedBox(height: 24),

                          Align(
                            alignment: Alignment.centerLeft,
                            child: Text(past.source == 'imported' ? 'Rated by' : 'Readers',
                                style: GoogleFonts.breeSerif(fontSize: 16)),
                          ),
                          const SizedBox(height: 8),
                          if (_loading)
                            Padding(
                              padding: EdgeInsets.all(16),
                              child: CircularProgressIndicator(color: context.colors.accent),
                            )
                          else if (_results.isEmpty)
                            Padding(
                              padding: const EdgeInsets.all(16),
                              child: Text(
                                past.source == 'imported' 
                                  ? 'Nobody has rated this yet.' 
                                  : 'No reading history.',
                                style: GoogleFonts.figtree(
                                    fontSize: 13, color: context.colors.textFaint),
                              ),
                            ),
                          for (final r in _results) _tile(r),
                          if (widget.canManage) ...[
                            const SizedBox(height: 28),
                            TextButton(
                              onPressed: _remove,
                              child: Text('Remove from past books',
                                  style: GoogleFonts.figtree(color: context.colors.accent)),
                            ),
                          ],
                        ],
                      ),
                    ),
                  ),
          ),
          GoBackHeaderTab(
            pageName: "Past Book",
            goBackLabel: "Go Back",
            onPressed: () => Navigator.pop(context),
          ),
        ],
      ),
    );
  }

  ButtonStyle get _outlined => OutlinedButton.styleFrom(
    foregroundColor: context.colors.accent,
    side: BorderSide(color: context.colors.accent),
  );

  Widget _copyBox() {
    String text;
    if (_saved) {
      text =
          'Saved on this phone with all comments, pictures and profiles. Tap the cover to open it.';
    } else if (past.canSaveCopy) {
      final d = past.cleanupAfter!;
      text =
          'Save ${_withBook ? 'the book with ' : ''}every comment, picture and GIF from the club before ${d.day}/${d.month}/${d.year}. After that they are deleted for everyone.';
    } else {
      text =
          'The shared copy has been deleted. If a member shares the comments they saved, open them here with your own EPUB.';
    }

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: context.colors.brand.withOpacity(0.07),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(text, style: GoogleFonts.figtree(fontSize: 13, height: 1.4)),
          const SizedBox(height: 10),
          Wrap(
            spacing: 10,
            runSpacing: 6,
            children: [
              if (_saved || past.canSaveCopy)
                FilledButton(
                  style: FilledButton.styleFrom(backgroundColor: context.colors.brand),
                  onPressed: _openCopy,
                  child: Text(_saved
                      ? 'Open saved copy'
                      : _withBook
                          ? 'Save the book and comments'
                          : 'Save the club\'s comments'),
                ),
              if (_saved)
                Builder(
                  builder: (button) => OutlinedButton(
                    style: _outlined,
                    onPressed: _busy ? null : () => _shareCopy(button),
                    child: Text(_busy ? 'Packing...' : 'Share the comments'),
                  ),
                )
              else if (!past.canSaveCopy)
                OutlinedButton(
                  style: _outlined,
                  onPressed: _busy ? null : _receiveCopy,
                  child: Text(_busy ? 'Opening...' : 'Open shared comments'),
                ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _tile(MemberResult r) {
    final pct = (r.progress * 100).round();
    final label = switch (r.outcome) {
      'read' => 'Read',
      'finished' => 'Finished',
      'dnf' => 'DNF',
      'unfinished' => 'Stopped reading',
      _ => "Didn't start",
    };
    final ImageProvider image = avatarProvider(r.avatar);

    return Container(
      padding: const EdgeInsets.symmetric(vertical: 12),
      decoration: BoxDecoration(
        border: Border(
            bottom: BorderSide(color: context.colors.text.withOpacity(0.06))),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          GestureDetector(
            onTap: () => openProfile(context, r.userId),
            child: CircleAvatar(radius: 20, backgroundImage: image),
          ),
          // CircleAvatar(radius: 20, backgroundImage: image),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                GestureDetector(
                  onTap: () => openProfile(context, r.userId),
                  child: Text(r.name, style: GoogleFonts.breeSerif(fontSize: 14)),
                ),
                // Text(r.name, style: GoogleFonts.breeSerif(fontSize: 14)),
                Text(
                  label,
                  style: GoogleFonts.figtree(
                    fontSize: 12,
                    color: r.outcome == 'finished' ? context.colors.accent : context.colors.textFaint,
                  ),
                ),
                if (r.stars != null) ...[
                  const SizedBox(height: 4),
                  _stars(r.stars!, 15),
                ],
              ],
            ),
          ),
          // Text('$pct%', style: GoogleFonts.figtree(fontSize: 14)),
          if (r.outcome != 'read') Text('$pct%', style: GoogleFonts.figtree(fontSize: 14)),
        ],
      ),
    );
  }
}