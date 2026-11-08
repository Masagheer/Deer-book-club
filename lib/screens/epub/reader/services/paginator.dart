import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import '../models/reader_models.dart';
import '../models/reader_settings.dart';
import '../reader_config.dart';
import 'span_builder.dart';

/// Measures text and fills screen-sized pages.
class Paginator {
  static Future<List<ReaderPage>> build(
    List<ReaderChapter> chapters,
    Size size,
    ReaderSettings settings,
  ) async {
    final double textWidth = size.width - ReaderConfig.hPad * 2;
    final double textHeight = math.max(
      120.0,
      size.height -
          ReaderConfig.topPad -
          ReaderConfig.footerHeight -
          ReaderConfig.safety,
    );
    final double bodyLineHeight = settings.fontSize * settings.lineHeight;

    // request every style the book uses, then wait for the real fonts
    final sb = SpanBuilder.of(settings);
    sb.warm(chapters);
    try {
      await GoogleFonts.pendingFonts();
    } catch (_) {}

    final pages = <ReaderPage>[];
    int globalChar = 0;
    int ticks = 0;

    for (int c = 0; c < chapters.length; c++) {
      List<ReaderPageItem> items = [];
      double used = 0;

      void flush() {
        if (items.isEmpty) return;
        pages.add(ReaderPage(c, items));
        items = [];
        used = 0;
      }

      for (final block in chapters[c].blocks) {
        final bool isHeading = block.heading;
        final double gap =
            isHeading ? ReaderConfig.headingGap : ReaderConfig.paraGap;
        final int blockStart = globalChar;
        int consumed = 0;
        String remaining = block.text;

        while (remaining.isNotEmpty) {
          // let the UI breathe while a big book is being measured
          if (++ticks % 60 == 0) {
            await Future<void>.delayed(Duration.zero);
          }

          final remRuns = isHeading
              ? const <StyleRun>[]
              : sliceRuns(block.runs, consumed, consumed + remaining.length);

          final painter = TextPainter(
            text: sb.build(remaining, remRuns, heading: isHeading),
            textDirection: TextDirection.ltr,
            textAlign: (isHeading || block.center)
                ? TextAlign.center
                : TextAlign.left,
          )..layout(maxWidth: textWidth);

          final double h = painter.height;
          final double available = textHeight - used;

          // keep a heading together with a few lines of text
          if (isHeading &&
              items.isNotEmpty &&
              h + bodyLineHeight * 3 > available) {
            painter.dispose();
            flush();
            continue;
          }

          // whole block fits on this page
          if (h <= available - 1) {
            items.add(
              ReaderPageItem(remaining, isHeading, blockStart + consumed,
                  center: block.center, runs: remRuns),
            );
            used += h + gap;
            painter.dispose();
            break;
          }

          // block doesn't fit: work out how many lines do
          final lines = painter.computeLineMetrics();
          if (lines.isEmpty) {
            items.add(
              ReaderPageItem(remaining, isHeading, blockStart + consumed,
                  center: block.center, runs: remRuns),
            );
            painter.dispose();
            break;
          }

          int fit = 0;
          double acc = 0;
          for (final line in lines) {
            if (acc + line.height <= available - 1) {
              acc += line.height;
              fit++;
            } else {
              break;
            }
          }

          // not enough room (or a lonely single line): start a new page
          final tooLittleRoom = fit == 0 || fit == 1;
          if (tooLittleRoom && items.isNotEmpty) {
            painter.dispose();
            flush();
            continue;
          }
          if (fit == 0) {
            fit = 1;
            acc = lines.first.height;
          }

          // find the character where the last fitting line ends
          final lastLineHeight = lines[fit - 1].height;
          final pos = painter.getPositionForOffset(
            Offset(textWidth / 2, acc - lastLineHeight / 2),
          );
          int end = painter.getLineBoundary(pos).end;
          painter.dispose();

          if (end <= 0 || end >= remaining.length) end = remaining.length;

          final chunk = remaining.substring(0, end).trimRight();
          items.add(ReaderPageItem(
            chunk,
            isHeading,
            blockStart + consumed,
            center: block.center,
            continues: !isHeading && !block.center,
            runs: isHeading
                ? const <StyleRun>[]
                : sliceRuns(block.runs, consumed, consumed + chunk.length),
          ));
          flush();

          final rest = remaining.substring(end);
          final trimmed = rest.trimLeft();
          consumed += end + (rest.length - trimmed.length);
          remaining = trimmed;
        }

        globalChar += block.text.length + 1;
      }

      flush(); // every chapter starts on a fresh page
    }

    return pages;
  }

  /// The page that contains a character position.
  static int pageForChar(List<ReaderPage> pages, int c) {
    int lo = 0, hi = pages.length - 1, ans = 0;
    while (lo <= hi) {
      final mid = (lo + hi) >> 1;
      if (pages[mid].startChar <= c) {
        ans = mid;
        lo = mid + 1;
      } else {
        hi = mid - 1;
      }
    }
    return ans;
  }
}