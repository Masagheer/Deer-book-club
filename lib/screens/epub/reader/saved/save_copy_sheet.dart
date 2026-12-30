import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import 'package:deer_bookclub_app/models/book.dart';

import '../../epub_reader_page.dart';
import '../copies/own_copies.dart';
import '../copies/own_copy_page.dart';
import 'saved_copy_service.dart';
import 'package:deer_bookclub_app/widgets/theme/app_colors.dart';

Future<void> showSaveCopySheet(BuildContext context, Book book) {
  return showModalBottomSheet(
    context: context,
    isScrollControlled: true,
    isDismissible: false,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(22)),
    ),
    builder: (_) => _SaveCopySheet(book: book),
  );
}

enum _Stage { preparing, needsCopy, ready, saving, done, error }

class _SaveCopySheet extends StatefulWidget {
  final Book book;
  const _SaveCopySheet({required this.book});

  @override
  State<_SaveCopySheet> createState() => _SaveCopySheetState();
}

class _SaveCopySheetState extends State<_SaveCopySheet> {
  static const pink = Color(0xFFE74265);

  _Stage _stage = _Stage.preparing;
  PreparedSave? _prepared;
  double _progress = 0;
  String _label = '';
  String _error = '';
  bool _alreadySaved = false;
  int _missing = 0;

  @override
  void initState() {
    super.initState();
    _prepare();
  }

  Future<void> _prepare() async {
    setState(() => _stage = _Stage.preparing);
    try {
      _alreadySaved = await SavedCopyService.isSaved(widget.book.id!);
      final p = await SavedCopyService.prepare(widget.book);
      if (!mounted) return;
      setState(() {
        _prepared = p;
        _stage = _Stage.ready;
      });
    } on NeedsOwnCopy {
      if (mounted) setState(() => _stage = _Stage.needsCopy);
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _error = e.toString().contains('no longer available')
            ? 'This book\'s file has already been removed.'
            : 'Could not get the book. Check your connection.';
        _stage = _Stage.error;
      });
    }
  }

  Future<void> _addCopy() async {
    final added = await Navigator.push<bool>(
      context,
      MaterialPageRoute(
        builder: (_) => OwnCopyPage(book: widget.book, doneLabel: 'Go on'),
      ),
    );
    if (added == true && mounted) _prepare();
  }

  Future<void> _save() async {
    setState(() {
      _stage = _Stage.saving;
      _progress = 0;
      _label = 'Starting…';
    });
    try {
      _missing = await SavedCopyService.save(_prepared!, (p, l) {
        if (mounted) {
          setState(() {
            _progress = p;
            _label = l;
          });
        }
      });
      if (mounted) setState(() => _stage = _Stage.done);
    } catch (e) {
      debugPrint('SAVE COPY ERROR: $e');
      if (!mounted) return;
      setState(() {
        _error = 'Could not save. Check your connection and storage space.';
        _stage = _Stage.error;
      });
    }
  }

  bool get _withBook => _prepared?.withBook ?? false;

  String _size(int? bytes) =>
      bytes == null ? '' : SavedCopyService.size(bytes);

  @override
  Widget build(BuildContext context) {
    final bottom = MediaQuery.of(context).padding.bottom;
    return Padding(
      padding: EdgeInsets.fromLTRB(24, 24, 24, 20 + bottom),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
              _withBook
                  ? 'Save the book and comments'
                  : 'Save the club\'s comments',
              style: GoogleFonts.breeSerif(fontSize: 22)),
          const SizedBox(height: 10),
          ..._body(),
        ],
      ),
    );
  }

  List<Widget> _body() {
    final grey = GoogleFonts.figtree(fontSize: 13, color: context.colors.textSoft);

    switch (_stage) {
      case _Stage.preparing:
        return [
          const SizedBox(height: 20),
          Center(child: CircularProgressIndicator(color: context.colors.accent)),
          const SizedBox(height: 20),
        ];

      case _Stage.needsCopy:
        return [
          Text(
            'To keep the club\'s comments, add your own EPUB of '
            '"${widget.book.title}" first. They are saved together with it.',
            style: grey.copyWith(height: 1.4),
          ),
          const SizedBox(height: 18),
          Row(
            children: [
              Expanded(
                child: TextButton(
                  onPressed: () => Navigator.pop(context),
                  child: Text('Skip',
                      style: GoogleFonts.figtree(color: context.colors.text)),
                ),
              ),
              Expanded(
                child: FilledButton(
                  style: FilledButton.styleFrom(backgroundColor: pink),
                  onPressed: _addCopy,
                  child: const Text('Add my EPUB'),
                ),
              ),
            ],
          ),
        ];

      case _Stage.ready:
        final size = _size(_prepared?.bytes);
        return [
          Text(
            _withBook
                ? 'Keep "${widget.book.title}" on your phone, with every '
                    'comment, reply, picture and GIF from the club. You can '
                    'open it later from the bookclub or your settings, even '
                    'offline, and share the comments with other members.'
                : 'Keep every comment, reply, picture and GIF from the club '
                    'on your phone, together with your own EPUB of '
                    '"${widget.book.title}". You can open it later from the '
                    'bookclub or your settings, even offline, and share the '
                    'comments with other members.',
            style: grey.copyWith(height: 1.4),
          ),
          const SizedBox(height: 10),
          Text(
            size.isEmpty ? 'Size: unknown' : 'Size: about $size',
            style: GoogleFonts.figtree(fontSize: 14, fontWeight: FontWeight.w600),
          ),
          if (_alreadySaved) ...[
            const SizedBox(height: 6),
            Text('You already saved this book. Saving again replaces it.',
                style: grey),
          ],
          const SizedBox(height: 18),
          Row(
            children: [
              Expanded(
                child: TextButton(
                  onPressed: () => Navigator.pop(context),
                  child: Text('Skip',
                      style: GoogleFonts.figtree(color: context.colors.text)),
                ),
              ),
              Expanded(
                child: FilledButton(
                  style: FilledButton.styleFrom(backgroundColor: pink),
                  onPressed: _save,
                  child: Text(size.isEmpty ? 'Save' : 'Save ($size)'),
                ),
              ),
            ],
          ),
        ];

      case _Stage.saving:
        return [
          const SizedBox(height: 10),
          LinearProgressIndicator(
            value: _progress,
            color: pink,
            backgroundColor: context.colors.track,
            minHeight: 6,
            borderRadius: BorderRadius.circular(4),
          ),
          const SizedBox(height: 10),
          Text(_label, style: grey),
          const SizedBox(height: 6),
          Text('Keep the app open until this finishes.', style: grey),
        ];

      case _Stage.done:
        return [
          Text(
            _missing == 0
                ? 'Saved. It\'s on your phone now.'
                : 'Saved, but $_missing ${_missing == 1 ? 'picture' : 'pictures'} '
                    'could not be downloaded. Try again on a better '
                    'connection, before the shared copy is deleted.',
            style: grey.copyWith(fontSize: 14, height: 1.4),
          ),
          const SizedBox(height: 18),
          Row(
            children: [
              Expanded(
                child: TextButton(
                  onPressed:
                      _missing == 0 ? () => Navigator.pop(context) : _save,
                  child: Text(_missing == 0 ? 'Close' : 'Try again',
                      style: GoogleFonts.figtree(color: context.colors.text)),
                ),
              ),
              Expanded(
                child: FilledButton(
                  style: FilledButton.styleFrom(backgroundColor: pink),
                  onPressed: () {
                    final nav = Navigator.of(context);
                    nav.pop();
                    nav.push(MaterialPageRoute(
                      builder: (_) =>
                          EpubReaderPage(book: widget.book, savedCopy: true),
                    ));
                  },
                  child: const Text('Open now'),
                ),
              ),
            ],
          ),
        ];

      case _Stage.error:
        return [
          Text(_error, style: grey.copyWith(color: context.colors.accent)),
          const SizedBox(height: 18),
          Row(
            children: [
              Expanded(
                child: TextButton(
                  onPressed: () => Navigator.pop(context),
                  child: Text('Close',
                      style: GoogleFonts.figtree(color: context.colors.text)),
                ),
              ),
              if (_prepared == null)
                Expanded(
                  child: FilledButton(
                    style: FilledButton.styleFrom(backgroundColor: pink),
                    onPressed: _prepare,
                    child: const Text('Try again'),
                  ),
                )
              else
                Expanded(
                  child: FilledButton(
                    style: FilledButton.styleFrom(backgroundColor: pink),
                    onPressed: _save,
                    child: const Text('Try again'),
                  ),
                ),
            ],
          ),
        ];
    }
  }
}