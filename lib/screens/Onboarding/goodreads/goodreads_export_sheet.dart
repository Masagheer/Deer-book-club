import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:deer_bookclub_app/widgets/buttons/animated_gradient_button.dart';
import 'package:deer_bookclub_app/widgets/goodreads/gr_widgets.dart';
import 'package:deer_bookclub_app/widgets/theme/app_colors.dart';

/// Screen B: how to export the Goodreads library (same sheet style as the
/// privacy policy: slides up, rounded, drag handle).
Future<void> showGoodreadsExportSheet(BuildContext context) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    barrierColor: Colors.black.withValues(alpha: 0.35),
    clipBehavior: Clip.antiAlias,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(26)),
    ),
    builder: (_) => const _ExportSheet(),
  );
}

class _ExportSheet extends StatelessWidget {
  const _ExportSheet();

  Widget _step(BuildContext context, int n, String title, String body) {
    return TintCard(
      plain: true,
      padding: const EdgeInsets.all(14),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 30,
            height: 30,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: context.colors.pinkTint,
              shape: BoxShape.circle,
            ),
            child: Text('$n',
                style: GoogleFonts.breeSerif(fontSize: 15, color: context.colors.accent)),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: GoogleFonts.breeSerif(fontSize: 16)),
                const SizedBox(height: 3),
                Text(
                  body,
                  style: GoogleFonts.figtree(
                      fontSize: 13.5, height: 1.35, color: context.colors.textSoft),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final bottom = MediaQuery.paddingOf(context).bottom;
    return FractionallySizedBox(
      heightFactor: 0.88,
      child: Column(
        children: [
          const SizedBox(height: 10),
          Container(
            width: 40,
            height: 4,
            decoration: BoxDecoration(
              color: context.colors.handle,
              borderRadius: BorderRadius.circular(2),
            ),
          ),
          Expanded(
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(22, 22, 22, 12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Eyebrow('Goodreads CSV'),
                  const SizedBox(height: 8),
                  const PageTitle('Export your library'),
                  const SizedBox(height: 8),
                  const PageSubtitle(
                      'You\'ll need Goodreads in a web browser. The export isn\'t in the Goodreads app.'),
                  const SizedBox(height: 18),
                  _step(context, 1, 'Open Goodreads on the web',
                      'Sign in at goodreads.com and open My Books.'),
                  const SizedBox(height: 10),
                  _step(context, 2, 'Choose Import and export',
                      'Find it in the left sidebar, then tap Export Library.'),
                  const SizedBox(height: 10),
                  _step(context, 3, 'Download the CSV',
                      'Wait for the export to finish, download goodreads_library_export.csv and come back here.'),
                  const SizedBox(height: 14),
                  TintCard(
                    padding: const EdgeInsets.all(12),
                    child: Text(
                      'Not downloading? Try Goodreads in your phone\'s browser (goodreads.com) instead of the app. The export is most reliable on the website.',
                      style: GoogleFonts.figtree(fontSize: 13, height: 1.35),
                    ),
                  ),
                  const SizedBox(height: 12),
                  Text(
                    'Your file is read on this phone and is never uploaded.',
                    style: GoogleFonts.figtree(fontSize: 12.5, color: context.colors.textHint),
                  ),
                ],
              ),
            ),
          ),
          Padding(
            padding: EdgeInsets.fromLTRB(22, 8, 22, 12 + bottom),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                AnimatedGradientButton(
                  label: 'Got it',
                  onPressed: () => Navigator.of(context).pop(),
                ),
                TextLink('Close instructions',
                    onTap: () => Navigator.of(context).pop()),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
