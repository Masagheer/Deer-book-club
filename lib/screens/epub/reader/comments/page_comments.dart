import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import '../models/reader_settings.dart';
import '../places/places_strip.dart';
import '../reader_config.dart';
import '../widgets/reader_sheet.dart';
import 'comment_models.dart';

/// "Just a hint": the only sign of comments, at the bottom of the page.
class CommentHint extends StatelessWidget {
  final int count;
  final List<String?> faces; // pictures of who started them, at most 2
  final ReaderPalette palette;
  final VoidCallback onTap;

  const CommentHint({
    super.key,
    required this.count,
    required this.faces,
    required this.palette,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final accent = palette.accent(context);
    final back = Color.alphaBlend(accent.withOpacity(0.14), palette.background);
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: onTap,
      child: SizedBox(
        height: ReaderConfig.footerHeight,
        child: Center(
          widthFactor: 1,
          child: Container(
            constraints: const BoxConstraints(minHeight: 32),
            padding: EdgeInsets.fromLTRB(faces.isEmpty ? 14 : 8, 4, 14, 4),
            decoration: BoxDecoration(
              color: back,
              borderRadius: BorderRadius.circular(18),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                for (final (i, f) in faces.indexed)
                  Align(
                    widthFactor: i == faces.length - 1 ? 1 : 0.7,
                    heightFactor: 1,
                    child: PlaceFace(avatar: f, size: 24, edge: back),
                  ),
                if (faces.isNotEmpty) const SizedBox(width: 6),
                Flexible(
                  child: Text(
                    count == 1 ? '1 comment here' : '$count comments here',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: GoogleFonts.figtree(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: accent,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Which conversation to open, when a page has more than one.
Future<CommentThread?> pickPageThread({
  required BuildContext context,
  required ReaderPalette palette,
  required List<CommentThread> threads,
}) => showReaderSheet<CommentThread>(
  context: context,
  palette: palette,
  title: 'Comments here',
  height: 0.5,
  child: Builder(
    builder: (context) => ListView(
      padding: const EdgeInsets.symmetric(vertical: 6),
      children: [
        for (final t in threads)
          InkWell(
            onTap: () => Navigator.pop(context, t),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      t.quote,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: GoogleFonts.breeSerif(
                        fontSize: 14,
                        height: 1.4,
                        color: palette.text,
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Text(
                    '${t.count}',
                    style: GoogleFonts.figtree(
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                      color: palette.accent(context),
                    ),
                  ),
                  Icon(Icons.chevron_right, size: 20, color: palette.muted),
                ],
              ),
            ),
          ),
      ],
    ),
  ),
);
