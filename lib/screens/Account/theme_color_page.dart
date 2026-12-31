import 'package:deer_bookclub_app/services/app_theme.dart';
import 'package:deer_bookclub_app/widgets/common/tap_target.dart';
import 'package:deer_bookclub_app/widgets/cards/option_card.dart';
import 'package:deer_bookclub_app/widgets/layout/step_page.dart';
import 'package:deer_bookclub_app/widgets/theme/app_colors.dart';
import 'package:deer_bookclub_app/widgets/theme/theme_color.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

/// The colour the app uses where it was always pink. A tap changes the whole
/// app at once and is kept, so there is nothing to save. The colours on offer,
/// and why there is no free picker, are in ThemeColor.
class ThemeColorPage extends StatelessWidget {
  const ThemeColorPage({super.key});

  static const _perRow = 4;

  @override
  Widget build(BuildContext context) => ValueListenableBuilder<ThemeColor>(
        valueListenable: AppTheme.color,
        builder: (context, chosen, _) => StepPage(
          title: 'App color',
          subtitle: 'Pick the color of the app on this phone. Every one is '
              'easy to read in light and dark mode.',
          buttonLabel: 'Done',
          onButton: () => Navigator.pop(context),
          children: [
            for (var i = 0; i < ThemeColor.values.length; i += _perRow)
              Padding(
                padding: const EdgeInsets.only(bottom: 18),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    for (final c in ThemeColor.values.skip(i).take(_perRow))
                      Expanded(child: _Swatch(c, selected: c == chosen)),
                  ],
                ),
              ),
            const SizedBox(height: 6),
            const _Preview(),
          ],
        ),
      );
}

class _Swatch extends StatelessWidget {
  final ThemeColor color;
  final bool selected;
  const _Swatch(this.color, {required this.selected});

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(color, dark: context.colors.isDark);
    return Semantics(
      button: true,
      selected: selected,
      label: color.label,
      excludeSemantics: true,
      onTap: () => AppTheme.setColor(color),
      child: TapTarget(
        minSize: 48,
        onTap: () => AppTheme.setColor(color),
        child: Column(
          children: [
            Container(
              width: 58,
              height: 58,
              padding: const EdgeInsets.all(4),
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                border: Border.all(
                  color: selected ? colors.brand : Colors.transparent,
                  width: 2.5,
                ),
              ),
              child: DecoratedBox(
                decoration:
                    BoxDecoration(color: colors.brand, shape: BoxShape.circle),
                child: selected
                    ? const Icon(Icons.check_rounded,
                        color: Colors.white, size: 26)
                    : null,
              ),
            ),
            const SizedBox(height: 6),
            Text(
              color.label,
              textAlign: TextAlign.center,
              style: GoogleFonts.figtree(
                fontSize: 13,
                height: 1.2,
                fontWeight: selected ? FontWeight.w700 : FontWeight.w400,
                color: context.colors.text,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// A little of everything the colour is used for: a pale box, an icon, small
/// text and a progress bar. The page's own button shows the rest.
class _Preview extends StatelessWidget {
  const _Preview();

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: c.card,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: c.fieldBorder, width: 1.2),
      ),
      child: Row(
        children: [
          const IconTile(icon: Icons.auto_stories_rounded),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Your current book',
                    style: GoogleFonts.breeSerif(fontSize: 17)),
                const SizedBox(height: 2),
                Text('Continue reading',
                    style: GoogleFonts.figtree(
                        fontSize: 13.5,
                        fontWeight: FontWeight.w600,
                        color: c.accent)),
                const SizedBox(height: 10),
                ClipRRect(
                  borderRadius: BorderRadius.circular(4),
                  child: LinearProgressIndicator(
                    value: 0.6,
                    minHeight: 6,
                    color: c.brand,
                    backgroundColor: c.track,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
