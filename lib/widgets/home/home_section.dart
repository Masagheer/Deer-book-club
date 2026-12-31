import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import 'package:deer_bookclub_app/widgets/theme/app_colors.dart';

/// Room left and right of everything on the homepage.
const double kHomeSide = 24;

/// A part of the homepage: its title, maybe a link on the right, and content.
/// The content reaches the edges of the screen, so rows can scroll under them.
class HomeSection extends StatelessWidget {
  final String title;
  final String? action;
  final VoidCallback? onAction;
  final Widget child;
  const HomeSection({
    super.key,
    required this.title,
    this.action,
    this.onAction,
    required this.child,
  });

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(top: 26),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: kHomeSide),
              child: Row(
                children: [
                  Expanded(
                    child: Text(title,
                        style: GoogleFonts.breeSerif(
                            fontSize: 18, color: context.colors.text)),
                  ),
                  if (action != null)
                    Semantics(
                      button: true,
                      child: GestureDetector(
                        behavior: HitTestBehavior.opaque,
                        onTap: onAction,
                        child: Padding(
                          padding: const EdgeInsets.fromLTRB(12, 6, 0, 6),
                          child: Text(action!,
                              style: GoogleFonts.figtree(
                                  fontSize: 13.5,
                                  fontWeight: FontWeight.w600,
                                  color: context.colors.accent)),
                        ),
                      ),
                    ),
                ],
              ),
            ),
            const SizedBox(height: 10),
            child,
          ],
        ),
      );
}

/// A slim card that suggests one thing to do, such as adding a book.
class HomeActionCard extends StatelessWidget {
  final IconData icon;
  final String title;
  final String text;
  final VoidCallback onTap;
  const HomeActionCard({
    super.key,
    required this.icon,
    required this.title,
    required this.text,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.symmetric(horizontal: kHomeSide),
        child: Semantics(
          button: true,
          child: GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: onTap,
            child: Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: context.colors.card,
                borderRadius: BorderRadius.circular(18),
                border: Border.all(color: context.colors.pinkTintBorder),
              ),
              child: Row(
                children: [
                  Container(
                    width: 44,
                    height: 44,
                    decoration: BoxDecoration(
                      color: context.colors.pinkTint,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Icon(icon, size: 22, color: context.colors.accent),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(title,
                            style: GoogleFonts.breeSerif(
                                fontSize: 15.5, color: context.colors.text)),
                        const SizedBox(height: 2),
                        Text(text,
                            style: GoogleFonts.figtree(
                                fontSize: 13,
                                height: 1.35,
                                color: context.colors.textHint)),
                      ],
                    ),
                  ),
                  const SizedBox(width: 6),
                  Icon(Icons.chevron_right_rounded,
                      color: context.colors.textFaint),
                ],
              ),
            ),
          ),
        ),
      );
}

/// My progress as a thin pink bar.
class HomeProgressBar extends StatelessWidget {
  final double value; // 0 to 1
  const HomeProgressBar(this.value, {super.key});

  @override
  Widget build(BuildContext context) => ClipRRect(
        borderRadius: BorderRadius.circular(20),
        child: LinearProgressIndicator(
          value: value,
          minHeight: 5,
          backgroundColor: context.colors.track,
          valueColor: const AlwaysStoppedAnimation(Color(0xFFE74265)),
        ),
      );
}
