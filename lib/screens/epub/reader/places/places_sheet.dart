import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import 'package:deer_bookclub_app/widgets/avatars/user_avatar.dart';

import '../models/reader_settings.dart';
import '../widgets/reader_sheet.dart';
import 'places.dart';

/// "Where everyone is": the furthest first, and people who haven't started
/// last.
Future<void> showPlacesSheet({
  required BuildContext context,
  required ReaderPalette palette,
  required List<PlacedReader> everyone,
  required String Function(int page) chapterOf,
  required bool showMe,
}) {
  final list = [...everyone]..sort((a, b) => b.part.compareTo(a.part));
  return showReaderSheet(
    context: context,
    palette: palette,
    title: 'Where everyone is',
    child: ListView(
      padding: const EdgeInsets.symmetric(vertical: 6),
      children: [
        for (final r in list)
          _PlaceRow(
            palette: palette,
            reader: r,
            chapter: r.page == null ? '' : chapterOf(r.page!),
            hidden: r.who.mine && !showMe,
          ),
      ],
    ),
  );
}

class _PlaceRow extends StatelessWidget {
  final ReaderPalette palette;
  final PlacedReader reader;
  final String chapter;
  final bool hidden;
  const _PlaceRow({
    required this.palette,
    required this.reader,
    required this.chapter,
    required this.hidden,
  });

  @override
  Widget build(BuildContext context) {
    final p = palette;
    final who = reader.who;
    final page = reader.page;
    final small = GoogleFonts.figtree(fontSize: 13, color: p.muted);
    final percent = (reader.part * 100).round();

    return ColoredBox(
      color: who.mine
          ? p.accent(context).withOpacity(0.14)
          : Colors.transparent,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 11),
        child: Row(
          children: [
            UserAvatar(avatarUrl: who.avatar, size: 40),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          who.mine ? 'You' : who.name,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: GoogleFonts.breeSerif(
                            fontSize: 16,
                            color: p.text,
                          ),
                        ),
                      ),
                      Text('$percent%', style: small),
                    ],
                  ),
                  const SizedBox(height: 1),
                  if (who.finished)
                    Text('Finished', style: small)
                  else if (page == null)
                    Text('Hasn’t started yet', style: small)
                  else
                    Row(
                      children: [
                        if (chapter.isNotEmpty)
                          Flexible(
                            child: Text(
                              chapter,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: small,
                            ),
                          ),
                        Text(
                          chapter.isEmpty
                              ? 'Page ${page + 1}'
                              : ', page ${page + 1}',
                          style: small,
                        ),
                      ],
                    ),
                  if (hidden) Text('Only you can see this', style: small),
                  const SizedBox(height: 7),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(2),
                    child: LinearProgressIndicator(
                      value: reader.part,
                      minHeight: 4,
                      backgroundColor: p.track,
                      color: who.mine ? p.accent(context) : p.muted,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
