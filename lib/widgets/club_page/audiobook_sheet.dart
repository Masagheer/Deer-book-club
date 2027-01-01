import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import 'package:deer_bookclub_app/models/book.dart';
import 'package:deer_bookclub_app/services/audiobook_link.dart';
import 'package:deer_bookclub_app/widgets/Fields/custom_input_field.dart';
import 'package:deer_bookclub_app/widgets/buttons/gradient_button.dart';
import 'package:deer_bookclub_app/widgets/theme/app_colors.dart';

/// Where the owner and admins add, change or remove the audiobook's website.
/// [onSave] gets the link, or null to remove it, and answers whether it worked.
/// True when something was saved.
Future<bool> showAudiobookSheet(
  BuildContext context, {
  required Book book,
  required Future<bool> Function(String? url) onSave,
}) async =>
    await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
      builder: (_) => _AudiobookSheet(book: book, onSave: onSave),
    ) ??
    false;

class _AudiobookSheet extends StatefulWidget {
  final Book book;
  final Future<bool> Function(String? url) onSave;
  const _AudiobookSheet({required this.book, required this.onSave});

  @override
  State<_AudiobookSheet> createState() => _AudiobookSheetState();
}

class _AudiobookSheetState extends State<_AudiobookSheet> {
  late final _link = TextEditingController(text: widget.book.audiobookUrl)
    ..addListener(() => setState(() => _failed = false));
  bool _busy = false;
  bool _failed = false;

  @override
  void dispose() {
    _link.dispose();
    super.dispose();
  }

  Future<void> _save(String? url) async {
    if (_busy) return;
    FocusScope.of(context).unfocus();
    setState(() {
      _busy = true;
      _failed = false;
    });
    final saved = await widget.onSave(url);
    if (!mounted) return;
    if (saved) {
      Navigator.pop(context, true);
    } else {
      setState(() {
        _busy = false;
        _failed = true;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final url = AudiobookLink.normalize(_link.text);
    final current = widget.book.audiobookUrl;
    final wrong = _link.text.trim().isNotEmpty && url == null;
    final note = GoogleFonts.figtree(
        fontSize: 13, height: 1.35, color: context.colors.textHint);
    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(24, 24, 24, 24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            Text('Audiobook link', style: GoogleFonts.breeSerif(fontSize: 21)),
            const SizedBox(height: 4),
            Text(
              'Paste the page where members can listen to ${widget.book.title}.',
              style: GoogleFonts.figtree(
                  fontSize: 14, height: 1.4, color: context.colors.textHint),
            ),
            const SizedBox(height: 22),
            CustomInputField(
              label: 'Link',
              textController: _link,
              enableError: wrong,
              errorMessage: 'That doesn\'t look like a link',
            ),
            if (!wrong) ...[
              const SizedBox(height: 8),
              Text(
                url == null
                    ? 'Spotify, Audible, YouTube, LibriVox or any other website.'
                    : 'Members will see "Listen on ${AudiobookLink.siteName(url)}".',
                style: note,
              ),
            ],
            const SizedBox(height: 20),
            if (_failed) ...[
              Text('Couldn\'t save that. Check your connection and try again.',
                  style: note.copyWith(color: context.colors.error)),
              const SizedBox(height: 10),
            ],
            GradientButton(
              label: 'Save',
              loading: _busy,
              enabled: url != null && url != current && !_busy,
              onPressed: () => _save(url),
            ),
            if (current != null) ...[
              const SizedBox(height: 8),
              Center(
                child: TextButton(
                  onPressed: _busy ? null : () => _save(null),
                  child: Text('Remove the link',
                      style: GoogleFonts.figtree(
                          fontSize: 15,
                          fontWeight: FontWeight.w600,
                          color: context.colors.accent)),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
