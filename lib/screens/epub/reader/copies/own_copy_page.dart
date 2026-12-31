import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:url_launcher/url_launcher.dart';

import 'package:deer_bookclub_app/models/book.dart';
import 'package:deer_bookclub_app/widgets/books/pick_book_file.dart';
import 'package:deer_bookclub_app/widgets/cards/option_card.dart';
import 'package:deer_bookclub_app/widgets/layout/step_page.dart';
import 'package:deer_bookclub_app/widgets/theme/app_colors.dart';

import '../saved/saved_copy_service.dart';
import 'epub_check.dart';
import 'own_copies.dart';

/// My own EPUB of a club book: where to get it, adding it, replacing it and
/// removing it. Closes with true when the reader wants to go on with the copy
/// they have.
class OwnCopyPage extends StatefulWidget {
  final Book book;
  final String doneLabel;
  const OwnCopyPage({
    super.key,
    required this.book,
    this.doneLabel = 'Read now',
  });

  @override
  State<OwnCopyPage> createState() => _OwnCopyPageState();
}

class _OwnCopyPageState extends State<OwnCopyPage> {
  OwnCopy? _copy;
  BookAccess? _access;
  bool _loaded = false;
  bool _busy = false;
  String? _problem;

  String get _id => widget.book.id!;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final copy = await OwnCopies.find(_id);
    if (!mounted) return;
    setState(() {
      _copy = copy;
      _loaded = true;
    });
    try {
      final access = await BookAccess.of(_id);
      if (mounted) setState(() => _access = access);
    } catch (e) {
      debugPrint('BOOK ACCESS ERROR: $e'); // only the link is missing then
    }
  }

  Future<void> _add() async {
    final String? path;
    try {
      path = await pickBookFile(context);
    } on EpubProblem catch (e) {
      if (mounted) setState(() => _problem = e.message);
      return;
    } catch (e) {
      debugPrint('PICK EPUB ERROR: $e');
      if (mounted) setState(() => _problem = 'Couldn\'t open that file.');
      return;
    }
    if (path == null || !mounted) return;
    setState(() {
      _busy = true;
      _problem = null;
    });
    final replacing = _copy != null;
    try {
      await OwnCopies.add(_id, path);
      final copy = await OwnCopies.find(_id);
      if (!mounted) return;
      setState(() => _copy = copy);
      showNote(context, replacing ? 'Your copy was replaced.' : 'It\'s a match!');
    } on EpubProblem catch (e) {
      if (mounted) setState(() => _problem = e.message);
    } catch (e) {
      debugPrint('ADD OWN COPY ERROR: $e');
      if (mounted) {
        setState(() => _problem =
            'Couldn\'t check that file. Look at your connection and try again.');
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _remove() async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Remove your copy?'),
        content: const Text(
            'The file is removed from the app. Your progress, highlights, '
            'notes and comments stay, and you can add a copy again anytime.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            child:
                Text('Remove', style: TextStyle(color: context.colors.accent)),
          ),
        ],
      ),
    );
    if (ok != true || !mounted) return;
    setState(() {
      _busy = true;
      _problem = null;
    });
    try {
      await OwnCopies.remove(_id);
      if (mounted) setState(() => _copy = null);
    } catch (e) {
      debugPrint('REMOVE OWN COPY ERROR: $e');
      if (mounted) setState(() => _problem = 'Couldn\'t remove it. Try again.');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _openLink(String link) async {
    var ok = false;
    try {
      ok = await launchUrl(Uri.parse(link),
          mode: LaunchMode.externalApplication);
    } catch (e) {
      debugPrint('BOOK LINK ERROR: $e');
    }
    if (!ok && mounted) showNote(context, 'Couldn\'t open that link.');
  }

  List<Widget> _children() {
    final copy = _copy;
    final link = _access?.link;
    // whoever added the book, or everyone while the club's file is shared
    final hasClubFile = _access?.file == 'club';
    return [
      if (copy != null) ...[
        InfoNote(
          icon: Icons.check_circle_outline_rounded,
          title: copy.name,
          body: '${SavedCopyService.size(copy.bytes)}, only on this phone',
        ),
        const SizedBox(height: 12),
        OptionCard(
          leading: const IconTile(icon: Icons.swap_horiz_rounded),
          title: 'Replace it',
          subtitle: 'Use another file of the same book',
          onTap: _busy ? () {} : _add,
        ),
        const SizedBox(height: 12),
        OptionCard(
          leading: const IconTile(icon: Icons.delete_outline_rounded),
          title: 'Remove it',
          subtitle: 'Your progress, notes and comments stay',
          onTap: _busy ? () {} : _remove,
        ),
      ] else ...[
        if (hasClubFile) ...[
          const InfoNote(
            icon: Icons.menu_book_rounded,
            title: 'You can already read this book',
            body: 'You\'re reading the bookclub\'s file. You can still use a '
                'copy of your own instead.',
          ),
          const SizedBox(height: 12),
        ],
        if (link != null) ...[
          OptionCard(
            leading: const IconTile(icon: Icons.open_in_new_rounded),
            title: 'Get the book',
            subtitle: 'Opens ${(Uri.tryParse(link)?.host ?? link).replaceFirst('www.', '')}',
            onTap: () => _openLink(link),
          ),
          const SizedBox(height: 12),
        ] else if (_access != null && !hasClubFile) ...[
          const InfoNote(
            icon: Icons.link_off_rounded,
            title: 'No link yet',
            body: 'Ask an admin of the bookclub where they got the book.',
          ),
          const SizedBox(height: 12),
        ],
        const InfoNote(
          icon: Icons.verified_user_outlined,
          title: 'Good to know',
          body: 'We check that your file is the same book. It stays on this '
              'phone, and nobody else gets it. It has to be an EPUB or a PDF '
              'without a shop lock (DRM). A PDF is turned into an EPUB, with '
              'only its text.',
        ),
      ],
      if (_problem != null) ...[
        const SizedBox(height: 14),
        Semantics(
          liveRegion: true,
          child: Text(
            _problem!,
            style: GoogleFonts.figtree(
                fontSize: 14, height: 1.4, color: context.colors.error),
          ),
        ),
      ],
    ];
  }

  @override
  Widget build(BuildContext context) {
    final has = _copy != null;
    return StepPage(
      key: ValueKey(has), // the page fades in again with its new content
      title: has ? 'Your copy' : 'Add your copy',
      subtitle: has
          ? 'You\'re reading "${widget.book.title}" from your own file. '
              'The bookclub\'s comments show up in it.'
          : 'Everyone reads "${widget.book.title}" from their own file. Add '
              'yours, and you\'ll all see the same comments.',
      busy: _busy,
      buttonLabel: !_loaded
          ? null
          : has
              ? widget.doneLabel
              : 'Choose my file',
      onButton: has ? () => Navigator.pop(context, true) : _add,
      children: _loaded ? _children() : const [],
    );
  }
}
