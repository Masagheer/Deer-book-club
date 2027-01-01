import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import '../models/reader_settings.dart';
import 'history_models.dart';

enum GoBackChoice { go, look }

/// Asks before my place moves to where I was on that day.
Future<GoBackChoice?> showGoBackSheet({
  required BuildContext context,
  required ReaderPalette palette,
  required HistoryRow row,
  required double progress, // now
  required bool open, // the club is still reading it
  required bool comments, // they are shown in the book
}) {
  final p = palette;
  final page = row.page + 1;
  final back = row.part < progress;
  final day = historyDay(row.day, DateTime.now());
  final when = day == 'Today' ? 'today' : 'on $day';
  final time = row.timed
      ? ' at ${TimeOfDay.fromDateTime(row.at).format(context)}'
      : '';
  String percent(double part) => '${(part * 100).round()}%';

  final points = open
      ? [
          'Your progress goes from ${percent(progress)} to '
              '${percent(row.part)}, for your friends too.',
          if (back && progress >= 0.999)
            'The book doesn’t count as finished any more.',
          if (!back && row.part >= 0.999) 'The book counts as finished.',
          if (comments)
            back
                ? 'Comments and chats after page $page hide again until you '
                      'reach them.'
                : 'Comments and chats up to page $page show again.',
          'What you wrote stays, and so do your streak and reading time.',
        ]
      : ['Your club finished this book, so your progress stays as it is.'];

  final shape = RoundedRectangleBorder(borderRadius: BorderRadius.circular(14));
  final label = GoogleFonts.figtree(fontSize: 15, fontWeight: FontWeight.w600);

  return showModalBottomSheet<GoBackChoice>(
    context: context,
    isScrollControlled: true,
    backgroundColor: p.bar,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(22)),
    ),
    builder: (context) => SafeArea(
      top: false,
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 12),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Center(
              child: Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: p.track,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            ),
            const SizedBox(height: 20),
            Text(
              open ? 'Go back to page $page?' : 'Look at page $page?',
              style: GoogleFonts.breeSerif(fontSize: 22, color: p.text),
            ),
            const SizedBox(height: 2),
            Text(
              'Where you were $when$time',
              style: GoogleFonts.figtree(fontSize: 13, color: p.muted),
            ),
            const SizedBox(height: 16),
            for (final point in points)
              Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Container(
                      width: 5,
                      height: 5,
                      margin: const EdgeInsets.only(top: 8, right: 10),
                      decoration: BoxDecoration(
                        color: p.accent(context),
                        shape: BoxShape.circle,
                      ),
                    ),
                    Expanded(
                      child: Text(
                        point,
                        style: GoogleFonts.figtree(
                          fontSize: 14,
                          height: 1.45,
                          color: p.text,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            const SizedBox(height: 10),
            if (open) ...[
              FilledButton(
                onPressed: () => Navigator.pop(context, GoBackChoice.go),
                style: FilledButton.styleFrom(
                  backgroundColor: p.accent(context),
                  foregroundColor: Colors.white,
                  minimumSize: const Size(0, 50),
                  shape: shape,
                  textStyle: label,
                ),
                child: Text('Go back to page $page'),
              ),
              const SizedBox(height: 10),
            ],
            OutlinedButton(
              onPressed: () => Navigator.pop(context, GoBackChoice.look),
              style: OutlinedButton.styleFrom(
                foregroundColor: p.text,
                side: BorderSide(color: p.muted),
                minimumSize: const Size(0, 50),
                shape: shape,
                textStyle: label,
              ),
              child: const Text('Just look at the page'),
            ),
            const SizedBox(height: 4),
            TextButton(
              onPressed: () => Navigator.pop(context),
              style: TextButton.styleFrom(
                foregroundColor: p.muted,
                minimumSize: const Size(0, 46),
                textStyle: label,
              ),
              child: const Text('Cancel'),
            ),
          ],
        ),
      ),
    ),
  );
}
