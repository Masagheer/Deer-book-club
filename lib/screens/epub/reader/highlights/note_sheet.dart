import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import '../models/reader_settings.dart';
import 'highlight_colors.dart';
import 'highlights.dart';
import '../reader_config.dart';

/// The note editor. [onSave] is called when the sheet closes, with the
/// note text ('' means "no note").
Future<void> showNoteSheet({
  required BuildContext context,
  required ReaderPalette palette,
  required ReaderHighlight highlight,
  required ValueChanged<int> onColor,
  required ValueChanged<String> onSave,
}) async {
  final controller = TextEditingController(text: highlight.note ?? '');
  bool deleted = false;

  await showModalBottomSheet(
    context: context,
    isScrollControlled: true,
    backgroundColor: palette.bar,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(18)),
    ),
    builder: (ctx) {
      return _NoteSheet(
        palette: palette,
        highlight: highlight,
        controller: controller,
        onColor: onColor,
        onDelete: () {
          deleted = true;
          Navigator.pop(ctx);
        },
        onDone: () => Navigator.pop(ctx),
      );
    },
  );

  onSave(deleted ? '' : controller.text.trim());

  // the sheet is still sliding away for a moment, so dispose a bit later
  Future.delayed(const Duration(milliseconds: 500), controller.dispose);
}

class _NoteSheet extends StatefulWidget {
  final ReaderPalette palette;
  final ReaderHighlight highlight;
  final TextEditingController controller;
  final ValueChanged<int> onColor;
  final VoidCallback onDelete;
  final VoidCallback onDone;

  const _NoteSheet({
    required this.palette,
    required this.highlight,
    required this.controller,
    required this.onColor,
    required this.onDelete,
    required this.onDone,
  });

  @override
  State<_NoteSheet> createState() => _NoteSheetState();
}

class _NoteSheetState extends State<_NoteSheet> {
  late int _color = widget.highlight.colorIndex;

  @override
  Widget build(BuildContext context) {
    final p = widget.palette;
    final h = widget.highlight;

    return Padding(
      // lifts the sheet above the keyboard
      padding: EdgeInsets.only(bottom: MediaQuery.of(context).viewInsets.bottom),
      child: SafeArea(
        left: false,
        right: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 16, 20, 10),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              HighlightColorRow(
                size: 28,
                selected: _color,
                onPick: (i) {
                  setState(() => _color = i);
                  widget.onColor(i);
                },
              ),
              const SizedBox(height: 10),

              // the highlighted text
              IntrinsicHeight(
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Container(
                      width: 4,
                      decoration: BoxDecoration(
                        color: kHighlightColors[_color % kHighlightColors.length],
                        borderRadius: BorderRadius.circular(2),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        h.text,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: GoogleFonts.figtree(
                          fontSize: 13,
                          color: p.text.withOpacity(0.75),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 12),

              // the note (a normal text editor, so you can edit it any time)
              TextField(
                controller: widget.controller,
                autofocus: true,
                minLines: 3,
                maxLines: 6,
                textCapitalization: TextCapitalization.sentences,
                cursorColor: ReaderConfig.accentColor,
                style: GoogleFonts.figtree(fontSize: 15, color: p.text),
                decoration: InputDecoration(
                  hintText: 'Add a note…',
                  hintStyle: GoogleFonts.figtree(color: p.muted),
                  filled: true,
                  fillColor: p.text.withOpacity(0.06),
                  contentPadding: const EdgeInsets.all(12),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: BorderSide.none,
                  ),
                ),
              ),
              const SizedBox(height: 6),

              Row(
                children: [
                  if (h.hasNote)
                    TextButton.icon(
                      onPressed: widget.onDelete,
                      icon: Icon(Icons.delete_outline, color: p.muted),
                      label: Text(
                        'Delete note',
                        style: GoogleFonts.figtree(color: p.text),
                      ),
                    ),
                  const Spacer(),
                  TextButton(
                    onPressed: widget.onDone,
                    child: Text(
                      'Done',
                      style: GoogleFonts.figtree(
                        fontWeight: FontWeight.w700,
                        color: ReaderConfig.accentColor,
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}