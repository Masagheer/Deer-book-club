import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../models/reader_models.dart';
import '../services/span_builder.dart';

/// One block of text. If the paragraph is cut off at the bottom of a page,
/// its last line is stretched to full width (extra word spacing), since the
/// sentence goes on.
class PageText extends StatelessWidget {
  final String text;
  final List<StyleRun> runs;
  final bool heading;
  final SpanBuilder builder;
  final TextAlign align;
  final bool justifyLast;

  const PageText({
    super.key,
    required this.text,
    required this.runs,
    required this.heading,
    required this.builder,
    required this.align,
    required this.justifyLast,
  });

  @override
  Widget build(BuildContext context) {
    if (!justifyLast) {
      return Text.rich(
        builder.build(text, runs, heading: heading),
        textScaler: TextScaler.noScaling,
        textAlign: align,
      );
    }

    return LayoutBuilder(
      builder: (context, box) {
        final painter = TextPainter(
          text: builder.build(text, runs, heading: heading),
          textDirection: TextDirection.ltr,
        )..layout(maxWidth: box.maxWidth);

        int from = -1;
        double ws = 0;

        final lines = painter.computeLineMetrics();
        if (lines.isNotEmpty) {
          final last = lines.last;
          final pos = painter.getPositionForOffset(
            Offset(1, painter.height - last.height / 2),
          );
          final range = painter.getLineBoundary(pos);
          final a = range.start;
          final b = math.min(range.end, text.length);
          if (a >= 0 && b > a) {
            final spaces = ' '.allMatches(text.substring(a, b).trimRight()).length;
            final extra = box.maxWidth - last.width;
            if (spaces > 0 && extra > 2) {
              ws = (extra - 2) / spaces; // small margin so it never re-wraps
              from = a;
            }
          }
        }
        painter.dispose();

        return Text.rich(
          builder.build(text, runs, heading: heading, wsFrom: from, ws: ws),
          textScaler: TextScaler.noScaling,
          textAlign: align,
        );
      },
    );
  }
}