import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import '../models/reader_settings.dart';
import 'highlight_colors.dart';
import 'highlights.dart';

Future<void> showHighlightSheet({
  required BuildContext context,
  required ReaderPalette palette,
  required ReaderHighlight highlight,
  required ValueChanged<int> onColor,
  required VoidCallback onAddNote,
  required VoidCallback onDelete,
}) {
  return showModalBottomSheet(
    context: context,
    backgroundColor: palette.bar,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(18)),
    ),
    builder: (ctx) {
      return SafeArea(
        left: false,
        right: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 18, 14, 12),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                highlight.text,
                maxLines: 3,
                overflow: TextOverflow.ellipsis,
                style: GoogleFonts.figtree(
                  fontSize: 14,
                  color: palette.text.withOpacity(0.8),
                ),
              ),
              const SizedBox(height: 14),
              HighlightColorRow(
                size: 30,
                selected: highlight.colorIndex,
                onPick: (i) {
                  Navigator.pop(ctx);
                  onColor(i);
                },
              ),
              const SizedBox(height: 4),
              Row(
                children: [
                  TextButton.icon(
                    onPressed: () {
                      Navigator.pop(ctx);
                      onAddNote();
                    },
                    icon: Icon(Icons.note_add_outlined, color: palette.text),
                    label: Text(
                      'Add note',
                      style: GoogleFonts.figtree(color: palette.text),
                    ),
                  ),
                  const Spacer(),
                  TextButton.icon(
                    onPressed: () {
                      Navigator.pop(ctx);
                      onDelete();
                    },
                    icon: Icon(Icons.delete_outline, color: palette.muted),
                    label: Text(
                      'Remove',
                      style: GoogleFonts.figtree(color: palette.text),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      );
    },
  );
}