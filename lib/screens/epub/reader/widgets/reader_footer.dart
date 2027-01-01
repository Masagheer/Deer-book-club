import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import '../models/reader_models.dart';
import '../models/reader_settings.dart';
import '../reader_config.dart';

/// The small strip under the text: "Page X of Y" / "N pages left" + percent.
/// Tapping it cycles through the modes.
class ReaderFooter extends StatelessWidget {
  final ReaderPalette palette;
  final FooterMode mode;
  final int pageIndex;
  final List<ReaderPage> pages;
  final VoidCallback onTap;
  final Widget? hint; // in the middle: comments on this page

  const ReaderFooter({
    super.key,
    required this.palette,
    required this.mode,
    required this.pageIndex,
    required this.pages,
    required this.onTap,
    this.hint,
  });

  @override
  Widget build(BuildContext context) {
    final style = GoogleFonts.figtree(fontSize: 11, color: palette.muted);

    final int total = pages.length;
    final int percent = ((pageIndex + 1) / total * 100).round().clamp(0, 100);

    String leftText = '';
    if (mode == FooterMode.pageOfTotal) {
      leftText = 'Page ${pageIndex + 1} of $total';
    } else if (mode == FooterMode.leftInChapter) {
      final chapter = pages[pageIndex].chapterIndex;
      int left = 0;
      for (int i = pageIndex + 1;
          i < total && pages[i].chapterIndex == chapter;
          i++) {
        left++;
      }
      leftText = left == 0
          ? 'Last page of chapter'
          : '$left ${left == 1 ? 'page' : 'pages'} left in chapter';
    }

    return GestureDetector(
      behavior: HitTestBehavior.opaque, // the whole strip is tappable
      onTap: onTap,
      child: SizedBox(
        width: double.infinity, // stays full width even when empty
        height: ReaderConfig.footerHeight,
        child: Row(
          children: [
            Expanded(
              child: Text(mode == FooterMode.hidden ? '' : leftText,
                  maxLines: 2, overflow: TextOverflow.ellipsis, style: style),
            ),
            if (hint != null)
              ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 200),
                child: hint,
              ),
            Expanded(
              child: Text(mode == FooterMode.hidden ? '' : '$percent%',
                  textAlign: TextAlign.right, style: style),
            ),
          ],
        ),
      ),
    );
  }
}