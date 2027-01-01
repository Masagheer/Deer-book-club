import 'package:flutter/material.dart';

import '../comments/comment_models.dart';
import '../highlights/highlightable_text.dart';
import '../highlights/highlights.dart';
import '../models/reader_models.dart';
import '../models/reader_settings.dart';
import '../reader_config.dart';

/// One page: the text, with the footer strip underneath.
class ReaderPageContent extends StatelessWidget {
  final ReaderPage page;
  final ReaderSettings settings;
  final List<ReaderHighlight> highlights;
  final List<CommentThread> threads;
  final ({int start, int end})? searchHit;
  final void Function(int start, int end, int colorIndex, String text)
      onHighlight;
  final void Function(int start, int end, String text) onAddNote;
  final void Function(int start, int end, String text)? onComment;
  final void Function(ReaderHighlight) onTapHighlight;
  final void Function(CommentThread) onTapThread;
  final VoidCallback onTap;
  final ValueChanged<bool> onSelectionActive;
  final Widget footer;
  final Widget? ending; // fills what the text leaves free

  const ReaderPageContent({
    super.key,
    required this.page,
    required this.settings,
    required this.highlights,
    required this.threads,
    required this.searchHit,
    required this.onHighlight,
    required this.onAddNote,
    required this.onComment,
    required this.onTapHighlight,
    required this.onTapThread,
    required this.onTap,
    required this.onSelectionActive,
    required this.footer,
    this.ending,
  });

  @override
  Widget build(BuildContext context) {
    final bool justify = settings.align == ReaderAlign.justify;
    final body = settings.bodyStyle;
    final heading = settings.headingStyle;
    final palette = settings.palette;

    return Theme(
      data: Theme.of(context).copyWith(
        textSelectionTheme: TextSelectionThemeData(
          cursorColor: palette.accent(context),
          selectionColor: palette.accent(context).withOpacity(0.28),
          selectionHandleColor: palette.accent(context),
        ),
      ),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(
          ReaderConfig.leftPad,
          ReaderConfig.topPad,
          ReaderConfig.rightPad,
          0,
        ),
        child: Column(
          children: [
            Expanded(
              child: LayoutBuilder(
                builder: (context, box) {
                  // if a page is ever too tall, shrink it a little
                  // instead of cutting text off
                  final text = FittedBox(
                    fit: BoxFit.scaleDown,
                    alignment: Alignment.topLeft,
                    child: SizedBox(
                      width: box.maxWidth,
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          for (int i = 0; i < page.items.length; i++)
                            Padding(
                              padding: EdgeInsets.only(
                                bottom: i == page.items.length - 1
                                    ? 0
                                    : (page.items[i].heading
                                        ? ReaderConfig.headingGap
                                        : ReaderConfig.paraGap),
                              ),
                              child: _item(
                                page.items[i],
                                page.items[i].heading ? heading : body,
                                justify,
                                palette,
                              ),
                            ),
                        ],
                      ),
                    ),
                  );
                  if (ending == null) return text;
                  return Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      ConstrainedBox(
                        constraints: BoxConstraints(maxHeight: box.maxHeight),
                        child: text,
                      ),
                      Expanded(child: ending!),
                    ],
                  );
                },
              ),
            ),
            // keeps the footer lined up with the text, not the note gutter
            Padding(
              padding: const EdgeInsets.only(right: ReaderConfig.noteGutter),
              child: footer,
            ),
          ],
        ),
      ),
    );
  }

  Widget _item(
    ReaderPageItem item,
    TextStyle style,
    bool justify,
    ReaderPalette palette,
  ) {
    final int s = item.startChar;
    final int e = item.startChar + item.text.length;
    final mine = highlights.where((h) => h.end > s && h.start < e).toList();
    final myThreads = threads.where((t) => t.end > s && t.start < e).toList();

    // only pass the search hit to the text it touches
    ({int start, int end})? hit;
    final sh = searchHit;
    if (sh != null && sh.end > s && sh.start < e) hit = sh;

    // new key whenever highlights, notes, comments or the search hit change
    final signature = Object.hash(
      Object.hashAll(
        mine.map((h) =>
            Object.hash(h.id, h.start, h.end, h.colorIndex, h.note)),
      ),
      Object.hashAll(
        myThreads.map((t) => Object.hash(t.id, t.start, t.end, t.count)),
      ),
      hit?.start,
      hit?.end,
    );

    return HighlightableText(
      key: ValueKey('$s|$signature'),
      text: item.text,
      startChar: s,
      style: style,
      align: (item.heading || item.center)
          ? TextAlign.center
          : (justify ? TextAlign.justify : TextAlign.left),
      palette: palette,
      highlights: mine,
      threads: myThreads,
      searchHit: hit,
      onHighlight: onHighlight,
      onAddNote: onAddNote,
      onComment: onComment,
      onTapHighlight: onTapHighlight,
      onTapThread: onTapThread,
      onTap: onTap,
      onSelectionActive: onSelectionActive,
    );
  }
}