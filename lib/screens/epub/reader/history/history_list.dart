import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import '../models/reader_settings.dart';
import 'history_models.dart';

/// The History tab: the days this book was read, the newest first.
class HistoryList extends StatefulWidget {
  final ReaderPalette palette;
  final Future<BookHistory?> Function() load;
  final void Function(BookHistory history, HistoryRow row) onOpen;

  const HistoryList({
    super.key,
    required this.palette,
    required this.load,
    required this.onOpen,
  });

  @override
  State<HistoryList> createState() => _HistoryListState();
}

class _HistoryListState extends State<HistoryList> {
  late Future<BookHistory?> _history = widget.load();

  @override
  Widget build(BuildContext context) {
    final p = widget.palette;
    final small = GoogleFonts.figtree(fontSize: 13, color: p.muted);

    Widget message(String text, {Widget? button}) => Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              text,
              textAlign: TextAlign.center,
              style: GoogleFonts.figtree(
                fontSize: 14,
                height: 1.4,
                color: p.muted,
              ),
            ),
            if (button != null) ...[const SizedBox(height: 8), button],
          ],
        ),
      ),
    );

    return FutureBuilder(
      future: _history,
      builder: (context, snap) {
        if (snap.connectionState != ConnectionState.done) {
          return Center(
            child: CircularProgressIndicator(color: p.accent(context)),
          );
        }
        final history = snap.data;
        if (history == null) {
          return message(
            'Your history couldn’t load. Check your connection.',
            button: TextButton(
              onPressed: () => setState(() {
                _history = widget.load();
              }),
              style: TextButton.styleFrom(foregroundColor: p.accent(context)),
              child: const Text('Try again'),
            ),
          );
        }
        if (history.rows.isEmpty) {
          return message(
            'The days you read this book will show here, with how far you got.',
          );
        }
        final now = DateTime.now();
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 14),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _Stat(
                    p,
                    '${history.days}',
                    history.days == 1 ? 'day read' : 'days read',
                  ),
                  _Stat(p, historyTime(history.seconds), 'reading time'),
                  _Stat(
                    p,
                    '${history.pagesADay}',
                    history.pagesADay == 1 ? 'page a day' : 'pages a day',
                  ),
                ],
              ),
            ),
            Divider(height: 1, color: p.track),
            Expanded(
              child: ListView.builder(
                padding: EdgeInsets.zero,
                itemCount: history.rows.length + 1,
                itemBuilder: (context, i) => i == 0
                    ? Padding(
                        padding: const EdgeInsets.fromLTRB(20, 14, 20, 6),
                        child: Text(
                          'Tap a day to go back to where you were.',
                          style: small,
                        ),
                      )
                    : _DayRow(
                        palette: p,
                        row: history.rows[i - 1],
                        now: now,
                        newest: i == 1,
                        onTap: () =>
                            widget.onOpen(history, history.rows[i - 1]),
                      ),
              ),
            ),
            Divider(height: 1, color: p.track),
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 14, 20, 14),
              child: Text('Only you can see this.', style: small),
            ),
          ],
        );
      },
    );
  }
}

class _Stat extends StatelessWidget {
  final ReaderPalette palette;
  final String value;
  final String label;
  const _Stat(this.palette, this.value, this.label);

  @override
  Widget build(BuildContext context) => Expanded(
    child: Column(
      children: [
        FittedBox(
          fit: BoxFit.scaleDown,
          child: Text(
            value,
            style: GoogleFonts.breeSerif(fontSize: 20, color: palette.text),
          ),
        ),
        const SizedBox(height: 2),
        Text(
          label,
          textAlign: TextAlign.center,
          style: GoogleFonts.figtree(fontSize: 12, color: palette.muted),
        ),
      ],
    ),
  );
}

class _DayRow extends StatelessWidget {
  final ReaderPalette palette;
  final HistoryRow row;
  final DateTime now;
  final bool newest;
  final VoidCallback onTap;

  const _DayRow({
    required this.palette,
    required this.row,
    required this.now,
    required this.newest,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final p = palette;
    final accent = p.accent(context);
    final day = historyDay(row.day, now);
    final here = newest && day == 'Today';
    final small = GoogleFonts.figtree(
      fontSize: 13,
      height: 1.35,
      color: p.muted,
    );
    final time = TimeOfDay.fromDateTime(row.at).format(context);

    return Material(
      color: here ? accent.withOpacity(0.14) : Colors.transparent,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 9),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      row.timed ? '$day, $time' : day,
                      style: GoogleFonts.figtree(
                        fontSize: 15,
                        fontWeight: FontWeight.w600,
                        color: here ? accent : p.text,
                      ),
                    ),
                    Text(switch (row.kind) {
                      HistoryKind.jumped => 'Jumped to page ${row.page + 1}',
                      HistoryKind.wentBack =>
                        'Went back to page ${row.page + 1}',
                      HistoryKind.read =>
                        '${row.first == row.last ? 'Page ${row.first + 1}' : 'Page ${row.first + 1} to ${row.last + 1}'}'
                            ' · ${historyTime(row.seconds)}',
                    }, style: small),
                    if (row.finished)
                      Text(
                        'Marked as finished',
                        style: small.copyWith(color: accent),
                      ),
                  ],
                ),
              ),
              const SizedBox(width: 14),
              SizedBox(
                width: 74,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Text(
                      '${(row.part * 100).round()}%',
                      style: GoogleFonts.figtree(fontSize: 13, color: p.text),
                    ),
                    const SizedBox(height: 5),
                    ClipRRect(
                      borderRadius: BorderRadius.circular(2),
                      child: LinearProgressIndicator(
                        value: row.part,
                        minHeight: 4,
                        backgroundColor: p.track,
                        color: here ? accent : p.muted,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
