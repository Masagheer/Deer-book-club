import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import 'package:deer_bookclub_app/widgets/theme/app_colors.dart';

/// The space left and right of everything on a bookclub's page.
const double kClubSide = 20;

/// A titled part of a bookclub's tab. No box around it: the title and the
/// space keep the parts apart.
class ClubSection extends StatelessWidget {
  final String title;
  final String? action;
  final VoidCallback? onAction;

  /// The child reaches the screen's edges, for rows that scroll sideways.
  final bool wide;
  final Widget child;

  const ClubSection({
    super.key,
    required this.title,
    this.action,
    this.onAction,
    this.wide = false,
    required this.child,
  });

  @override
  Widget build(BuildContext context) {
    const side = EdgeInsets.symmetric(horizontal: kClubSide);
    return Padding(
      padding: const EdgeInsets.only(bottom: 30),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: side,
            child: Row(
              children: [
                Expanded(
                  child:
                      Text(title, style: GoogleFonts.breeSerif(fontSize: 19)),
                ),
                if (action != null)
                  SectionLink(action!, onAction),
              ],
            ),
          ),
          const SizedBox(height: 10),
          wide ? child : Padding(padding: side, child: child),
        ],
      ),
    );
  }
}

/// The pink link in the top right of a part, such as Edit.
class SectionLink extends StatelessWidget {
  final String text;
  final VoidCallback? onTap;
  const SectionLink(this.text, this.onTap, {super.key});

  @override
  Widget build(BuildContext context) => GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 8, 0, 8),
          child: Text(text,
              style: GoogleFonts.figtree(
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                  color: context.colors.accent)),
        ),
      );
}

/// A step that ends something (leave, DNF): what it does in small grey text,
/// then the link itself.
class QuietAction extends StatelessWidget {
  final String text;
  final String link;
  final VoidCallback onTap;
  const QuietAction(
      {super.key, required this.text, required this.link, required this.onTap});

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.fromLTRB(36, 0, 36, 14),
        child: Column(
          children: [
            Text(text,
                textAlign: TextAlign.center,
                style: GoogleFonts.figtree(
                    fontSize: 12.5, height: 1.4, color: context.colors.textHint)),
            TextButton(
              onPressed: onTap,
              child: Text(link,
                  style: GoogleFonts.figtree(
                      fontSize: 15,
                      fontWeight: FontWeight.w600,
                      color: context.colors.accent)),
            ),
          ],
        ),
      );
}
