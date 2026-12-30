import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:google_fonts/google_fonts.dart';

import 'package:deer_bookclub_app/models/book.dart';
import 'package:deer_bookclub_app/screens/bookclub/completion/past_book_cover.dart';
import 'package:deer_bookclub_app/services/image_crop_service.dart';
import 'package:deer_bookclub_app/services/social_links.dart';
import 'package:deer_bookclub_app/widgets/Fields/custom_input_field.dart';
import 'package:deer_bookclub_app/widgets/buttons/animated_gradient_button.dart';
import 'package:deer_bookclub_app/widgets/club_page/club_book_tab.dart';
import 'package:deer_bookclub_app/widgets/club_page/club_section.dart';
import 'package:deer_bookclub_app/widgets/theme/app_colors.dart';

/// Edit mode of the Current book tab, for the owner and admins: the cover and
/// the title, then the three ways to end the book.
class CurrentBookEditor extends StatefulWidget {
  final Book book;

  /// Where members can get the book. Null hides the field: this book is read
  /// from the club's file.
  final String? link;

  /// True when it was saved.
  final Future<bool> Function(String title, File? cover, String? link) onSave;
  final VoidCallback onCancel;

  /// Whether there is something to lose by leaving.
  final ValueChanged<bool> onChanged;
  final VoidCallback onFinish;
  final VoidCallback onDrop;
  final VoidCallback onRemove;

  const CurrentBookEditor({
    super.key,
    required this.book,
    this.link,
    required this.onSave,
    required this.onCancel,
    required this.onChanged,
    required this.onFinish,
    required this.onDrop,
    required this.onRemove,
  });

  @override
  State<CurrentBookEditor> createState() => _CurrentBookEditorState();
}

class _CurrentBookEditorState extends State<CurrentBookEditor>
    with AutomaticKeepAliveClientMixin {
  // looking at another tab doesn't lose what was typed
  @override
  bool get wantKeepAlive => true;

  late final _title = TextEditingController(text: widget.book.title)
    ..addListener(_check);
  late final _link = TextEditingController(text: widget.link)
    ..addListener(_check);
  File? _cover; // picked, not saved yet
  bool _changed = false;
  bool _saving = false;

  String? get _error {
    final t = _title.text.trim();
    if (t.isEmpty) return 'Book name must not be empty';
    if (t.length > 100) return 'Book name must be 100 characters or less';
    return null;
  }

  bool get _linkChanged =>
      widget.link != null && _link.text.trim() != widget.link;

  bool get _linkWrong =>
      _linkChanged && SocialLinks.normalize(_link.text) == null;

  void _check() {
    final changed = _cover != null ||
        _linkChanged ||
        _title.text.trim() != widget.book.title;
    if (changed != _changed) widget.onChanged(changed);
    setState(() => _changed = changed);
  }

  Future<void> _pickCover() async {
    if (_saving) return;
    final picked =
        await ImageCropService.pickAndCrop(context, CropShape.bookCover);
    if (picked == null || !mounted) return;
    _cover = picked;
    _check();
  }

  Future<void> _save() async {
    FocusScope.of(context).unfocus();
    setState(() => _saving = true);
    // when it worked, the page closes edit mode
    await widget.onSave(_title.text.trim(), _cover,
        _linkChanged ? SocialLinks.normalize(_link.text) : null);
    if (mounted) setState(() => _saving = false);
  }

  @override
  void dispose() {
    _title.dispose();
    _link.dispose();
    super.dispose();
  }

  Widget _pen() => Container(
        width: 38,
        height: 38,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: context.colors.card,
          shape: BoxShape.circle,
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.16),
              blurRadius: 8,
              offset: const Offset(0, 2),
            ),
          ],
        ),
        child: SvgPicture.asset('assets/svgs/edit_pen.svg', width: 16),
      );

  Widget _step(IconData icon, String title, String text, VoidCallback onTap) =>
      InkWell(
        onTap: _saving ? null : onTap,
        child: Padding(
          padding:
              const EdgeInsets.symmetric(horizontal: kClubSide, vertical: 12),
          child: Row(
            children: [
              Icon(icon, size: 24, color: context.colors.accent),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(title, style: GoogleFonts.breeSerif(fontSize: 15.5)),
                    const SizedBox(height: 2),
                    Text(text,
                        style: GoogleFonts.figtree(
                            fontSize: 13, height: 1.35, color: context.colors.textHint)),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Icon(Icons.chevron_right_rounded, color: context.colors.inkLine),
            ],
          ),
        ),
      );

  @override
  Widget build(BuildContext context) {
    super.build(context);
    final cover = _cover;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        ClubSection(
          title: 'Edit book',
          action: 'Cancel',
          onAction: _saving ? null : widget.onCancel,
          child: Column(
            children: [
              Semantics(
                button: true,
                label: 'Change the cover',
                child: GestureDetector(
                  onTap: _pickCover,
                  child: BookCoverFrame(
                    corner: Positioned(right: 10, top: 10, child: _pen()),
                    child: cover != null
                        ? Image.file(cover, fit: BoxFit.cover)
                        : PastBookCover(widget.book),
                  ),
                ),
              ),
              const SizedBox(height: 26),
              CustomInputField(
                label: 'Book Name',
                textController: _title,
                enableError: _error != null,
                errorMessage: _error,
              ),
              if (widget.link != null) ...[
                const SizedBox(height: 14),
                CustomInputField(
                  label: 'Where members can get it',
                  textController: _link,
                  enableError: _linkWrong,
                  errorMessage: 'That doesn\'t look like a link',
                ),
              ],
              const SizedBox(height: 18),
              AnimatedGradientButton(
                label: 'Save',
                loading: _saving,
                enabled:
                    _changed && _error == null && !_linkWrong && !_saving,
                onPressed: _save,
              ),
            ],
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(kClubSide, 0, kClubSide, 4),
          child: Text('Done with this book?',
              style: GoogleFonts.breeSerif(fontSize: 19)),
        ),
        _step(
          Icons.check_circle_outline_rounded,
          'Mark as finished',
          'Closes the reading and counts it as read by the bookclub. Members who didn\'t finish it stay unfinished.',
          widget.onFinish,
        ),
        _step(
          Icons.do_not_disturb_on_outlined,
          'DNF for everyone',
          'You\'re all dropping it. It goes to Past books marked DNF and isn\'t counted.',
          widget.onDrop,
        ),
        _step(
          Icons.delete_outline_rounded,
          'Remove the book',
          'Deletes it with everyone\'s progress and comments, as if it was never here.',
          widget.onRemove,
        ),
      ],
    );
  }
}
