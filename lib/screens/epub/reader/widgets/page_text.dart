import 'package:flutter/material.dart';

/// One block of text. If the paragraph is cut off at the bottom of a page,
/// every line (including the last) is justified, since the sentence goes on.
class PageText extends StatelessWidget {
  final String text;
  final TextStyle style;
  final TextAlign align;
  final bool justifyAllLines;

  const PageText({
    super.key,
    required this.text,
    required this.style,
    required this.align,
    required this.justifyAllLines,
  });

  @override
  Widget build(BuildContext context) {
    if (!justifyAllLines) {
      return Text(
        text,
        textScaler: TextScaler.noScaling,
        textAlign: align,
        style: style,
      );
    }

    return LayoutBuilder(
      builder: (context, box) {
        final painter = TextPainter(
          text: TextSpan(text: text, style: style),
          textDirection: TextDirection.ltr,
        )..layout(maxWidth: box.maxWidth);

        // cut the text into the same lines the painter produced
        final lineTexts = <String>[];
        double y = 0;
        for (final line in painter.computeLineMetrics()) {
          final pos = painter.getPositionForOffset(
            Offset(1, y + line.height / 2),
          );
          final range = painter.getLineBoundary(pos);
          final s = text.substring(range.start, range.end).trim();
          if (s.isNotEmpty) lineTexts.add(s);
          y += line.height;
        }
        painter.dispose();

        return Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            for (final l in lineTexts)
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  for (final w in l.split(' '))
                    Text(
                      w,
                      softWrap: false,
                      textScaler: TextScaler.noScaling,
                      style: style,
                    ),
                ],
              ),
          ],
        );
      },
    );
  }
}