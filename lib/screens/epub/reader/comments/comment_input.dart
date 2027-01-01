import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import 'package:deer_bookclub_app/services/safety_service.dart';

import '../models/reader_settings.dart';
import 'comment_media_picker.dart';
import 'comment_service.dart';

/// Where comments and chat messages are written: text, and a picture, photo,
/// GIF or sticker.
class CommentInput extends StatefulWidget {
  final ReaderPalette palette;
  final String bookclubId;
  final TextEditingController controller;
  final FocusNode focus;
  final String hint;
  final String? note; // a line above the field, such as "Replying to Hana"
  final IconData? noteIcon;
  final VoidCallback? onCloseNote;
  final double bottomSafe;

  /// Saves it. What it throws is shown to the reader, who can try again.
  final Future<void> Function(String text, String? mediaUrl, String? mediaType)
  onSend;
  final Future<void> Function() onSent; // the field is empty again

  const CommentInput({
    super.key,
    required this.palette,
    required this.bookclubId,
    required this.controller,
    required this.focus,
    required this.hint,
    this.note,
    this.noteIcon,
    this.onCloseNote,
    required this.bottomSafe,
    required this.onSend,
    required this.onSent,
  });

  @override
  State<CommentInput> createState() => _CommentInputState();
}

class _CommentInputState extends State<CommentInput> {
  PendingMedia? _pending;
  bool _sending = false;
  String? _error;

  Future<void> _attach() async {
    FocusManager.instance.primaryFocus?.unfocus();
    try {
      final m = await pickAttachment(
        context: context,
        palette: widget.palette,
        bookclubId: widget.bookclubId,
      );
      if (m == null || !mounted) return;

      if (m.type == 'sticker') {
        await _send(sticker: m); // stickers send straight away
      } else {
        setState(() {
          _pending = m;
          _error = null;
        });
      }
    } catch (e) {
      debugPrint('ATTACH ERROR: $e');
      if (mounted) setState(() => _error = attachErrorMessage(e));
    }
  }

  Future<void> _send({PendingMedia? sticker}) async {
    final media = sticker ?? _pending;
    final text = sticker != null ? '' : widget.controller.text.trim();
    if ((text.isEmpty && media == null) || _sending) return;

    setState(() {
      _sending = true;
      _error = null;
    });

    try {
      // gallery pictures are uploaded now; the other kinds already have a link
      String? mediaUrl = media?.url;
      if (media?.file != null) {
        mediaUrl = await CommentService.uploadMedia(
          bookclubId: widget.bookclubId,
          file: media!.file!,
          ext: media.ext,
        );
      }
      await widget.onSend(text, mediaUrl, media?.type);
      if (!mounted) return;
      if (sticker == null) {
        widget.controller.clear();
        setState(() => _pending = null);
      }
      await widget.onSent();
    } catch (e) {
      debugPrint('COMMENT SEND ERROR: $e');
      if (mounted) {
        setState(
          () => _error = e.toString().contains('too big')
              ? 'That file is too big (max 8 MB).'
              : SafetyService.isBlockedWords(e)
              ? SafetyService.blockedWordsMessage
              : 'Could not send. Check your connection.',
        );
      }
    } finally {
      if (mounted) setState(() => _sending = false);
    }
  }

  Widget _pendingPreview(ReaderPalette p) {
    final m = _pending!;
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Align(
        alignment: Alignment.centerLeft,
        child: Stack(
          children: [
            ClipRRect(
              borderRadius: BorderRadius.circular(10),
              child: SizedBox(
                width: 90,
                height: 90,
                child: m.file != null
                    ? Image.file(m.file!, fit: BoxFit.cover)
                    : Image.network(
                        m.url!,
                        fit: BoxFit.cover,
                        errorBuilder: (_, __, ___) => Container(
                          color: p.track,
                          child: Icon(
                            Icons.broken_image_outlined,
                            color: p.muted,
                          ),
                        ),
                      ),
              ),
            ),
            Positioned(
              top: 3,
              right: 3,
              child: GestureDetector(
                onTap: () => setState(() => _pending = null),
                child: const CircleAvatar(
                  radius: 10,
                  backgroundColor: Colors.black54,
                  child: Icon(Icons.close, size: 13, color: Colors.white),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final p = widget.palette;
    return Container(
      decoration: BoxDecoration(
        color: p.bar,
        border: Border(top: BorderSide(color: p.track)),
      ),
      padding: EdgeInsets.fromLTRB(14, 8, 14, 10 + widget.bottomSafe),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (_error != null)
            Padding(
              padding: const EdgeInsets.fromLTRB(6, 0, 6, 6),
              child: Align(
                alignment: Alignment.centerLeft,
                child: Text(
                  _error!,
                  style: GoogleFonts.figtree(
                    fontSize: 12,
                    color: p.accent(context),
                  ),
                ),
              ),
            ),
          if (widget.note != null)
            Padding(
              padding: const EdgeInsets.only(bottom: 6),
              child: Row(
                children: [
                  if (widget.noteIcon != null) ...[
                    Icon(widget.noteIcon, size: 16, color: p.muted),
                    const SizedBox(width: 6),
                  ],
                  Expanded(
                    child: Text(
                      widget.note!,
                      style: GoogleFonts.figtree(fontSize: 12, color: p.muted),
                    ),
                  ),
                  if (widget.onCloseNote != null)
                    InkWell(
                      onTap: widget.onCloseNote,
                      child: Icon(Icons.close, size: 16, color: p.muted),
                    ),
                ],
              ),
            ),
          if (_pending != null) _pendingPreview(p),
          Container(
            decoration: BoxDecoration(
              border: Border.all(color: p.track),
              borderRadius: BorderRadius.circular(14),
            ),
            padding: const EdgeInsets.fromLTRB(4, 2, 6, 2),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Padding(
                  padding: const EdgeInsets.only(bottom: 2),
                  child: IconButton(
                    icon: Icon(
                      Icons.add_photo_alternate_outlined,
                      color: p.muted,
                    ),
                    onPressed: _sending ? null : _attach,
                  ),
                ),
                Expanded(
                  child: TextField(
                    controller: widget.controller,
                    focusNode: widget.focus,
                    minLines: 1,
                    maxLines: 4,
                    maxLength: 500,
                    buildCounter:
                        (
                          context, {
                          required currentLength,
                          required isFocused,
                          maxLength,
                        }) {
                          if (currentLength < 450) return null;
                          final atLimit = currentLength >= (maxLength ?? 500);
                          return Text(
                            atLimit
                                ? 'Limit reached ($currentLength / $maxLength)'
                                : '$currentLength / $maxLength',
                            style: GoogleFonts.figtree(
                              fontSize: 11,
                              color: atLimit ? p.accent(context) : p.muted,
                            ),
                          );
                        },
                    textCapitalization: TextCapitalization.sentences,
                    cursorColor: p.accent(context),
                    style: GoogleFonts.figtree(fontSize: 14, color: p.text),
                    decoration: InputDecoration(
                      hintText: widget.hint,
                      hintStyle: GoogleFonts.figtree(
                        fontSize: 14,
                        color: p.muted,
                      ),
                      border: InputBorder.none,
                      counterText: '',
                      contentPadding: const EdgeInsets.symmetric(vertical: 12),
                    ),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.only(bottom: 6),
                  child: GestureDetector(
                    onTap: () => _send(),
                    child: Container(
                      width: 34,
                      height: 34,
                      decoration: BoxDecoration(
                        color: p.accent(context),
                        borderRadius: BorderRadius.circular(9),
                      ),
                      child: _sending
                          ? const Padding(
                              padding: EdgeInsets.all(9),
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                color: Colors.white,
                              ),
                            )
                          : const Icon(
                              Icons.send_rounded,
                              color: Colors.white,
                              size: 18,
                            ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
