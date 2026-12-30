import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:deer_bookclub_app/widgets/theme/brand_colors.dart';
import 'package:deer_bookclub_app/widgets/theme/app_colors.dart';

// The settings of a person and of a bookclub are both made of these, so they
// always look the same. The page around them is SettingsListPage.

/// A titled part of a settings page.
class SettingsGroup extends StatelessWidget {
  final String title;
  final List<Widget> children;
  const SettingsGroup({super.key, required this.title, required this.children});

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(bottom: 26),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(28, 0, 28, 6),
              child: Text(title,
                  style: GoogleFonts.breeSerif(
                      fontSize: 18, color: context.colors.accent)),
            ),
            ...children,
          ],
        ),
      );
}

/// One row over a thin line: icon, title, what it is for, what it is set to
/// now, and an arrow.
class SettingsRow extends StatelessWidget {
  final IconData icon;
  final String title;
  final String description;
  final String? value; // short, like "Private" or "3 links"
  final int badge; // hidden at 0
  final VoidCallback onTap;
  const SettingsRow({
    super.key,
    required this.icon,
    required this.title,
    required this.description,
    this.value,
    this.badge = 0,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) => InkWell(
        onTap: onTap,
        child: Column(
          children: [
            Container(
              constraints: const BoxConstraints(minHeight: 62),
              padding: const EdgeInsets.fromLTRB(28, 10, 22, 10),
              child: Row(
                children: [
                  Icon(icon, size: 23, color: context.colors.accent),
                  const SizedBox(width: 16),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(title,
                            style: GoogleFonts.breeSerif(
                                fontSize: 15, color: context.colors.text)),
                        const SizedBox(height: 2),
                        Text(
                          description,
                          style: GoogleFonts.figtree(
                              fontSize: 12.5,
                              height: 1.3,
                              color: context.colors.textSoft),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 10),
                  if (value != null)
                    ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 96),
                      child: Text(
                        value!,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: GoogleFonts.figtree(
                            fontSize: 13, color: context.colors.textHint),
                      ),
                    ),
                  if (badge > 0)
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 9, vertical: 3),
                      decoration: BoxDecoration(
                        color: kBrandPink,
                        borderRadius: BorderRadius.circular(999),
                      ),
                      child: Text('$badge',
                          style: GoogleFonts.figtree(
                              fontSize: 13,
                              fontWeight: FontWeight.w600,
                              color: Colors.white)),
                    ),
                  const SizedBox(width: 4),
                  Icon(Icons.chevron_right_rounded,
                      color: context.colors.textHint, size: 22),
                ],
              ),
            ),
            Divider(
              height: 1,
              thickness: 1,
              indent: 20,
              endIndent: 20,
              color: context.colors.textHint.withValues(alpha: 0.5),
            ),
          ],
        ),
      );
}
