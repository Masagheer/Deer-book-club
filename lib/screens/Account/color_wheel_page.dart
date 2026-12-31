import 'package:deer_bookclub_app/services/app_theme.dart';
import 'package:deer_bookclub_app/widgets/buttons/gradient_button.dart';
import 'package:deer_bookclub_app/widgets/layout/step_page.dart';
import 'package:deer_bookclub_app/widgets/settings/color_wheel.dart';
import 'package:deer_bookclub_app/widgets/theme/app_colors.dart';
import 'package:deer_bookclub_app/widgets/theme/theme_color.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

/// Any colour from a wheel, with an answer right away on whether the app can
/// use it, and how it will look in light and dark mode. The app only changes
/// when "Use this color" is pressed.
class ColorWheelPage extends StatefulWidget {
  const ColorWheelPage({super.key});

  @override
  State<ColorWheelPage> createState() => _ColorWheelPageState();
}

class _ColorWheelPageState extends State<ColorWheelPage> {
  late HSVColor _hsv = HSVColor.fromColor(AppTheme.color.value.color);

  void _set(HSVColor v) => setState(() => _hsv = v);

  void _use() {
    AppTheme.setColor(ThemeColor.own(_hsv.toColor()));
    Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    final color = _hsv.toColor();
    final check = ThemeColor.check(color);
    final good = check == ColorCheck.good;
    return StepPage(
      title: 'Your own color',
      subtitle: 'Move around the wheel, then slide to make it lighter or '
          'darker.',
      buttonLabel: 'Use this color',
      onButton: good ? _use : null,
      children: [
        Center(child: ColorWheel(value: _hsv, onChanged: _set)),
        const SizedBox(height: 18),
        BrightnessSlider(value: _hsv, onChanged: _set),
        const SizedBox(height: 14),
        _Answer(
          check: check,
          onFix: () => _set(HSVColor.fromColor(ThemeColor.closest(color))),
        ),
        const SizedBox(height: 14),
        Row(
          children: [
            for (final dark in [false, true]) ...[
              if (dark) const SizedBox(width: 12),
              Expanded(
                child: _Look(AppColors.trying(color, dark: dark)),
              ),
            ],
          ],
        ),
      ],
    );
  }
}

class _Answer extends StatelessWidget {
  final ColorCheck check;
  final VoidCallback onFix;
  const _Answer({required this.check, required this.onFix});

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final good = check == ColorCheck.good;
    final (title, text) = switch (check) {
      ColorCheck.good => (
          'This color works',
          'It is easy to read in light and dark mode.'
        ),
      ColorCheck.tooLight => (
          'Too light',
          'White words on the buttons would be hard to read.'
        ),
      ColorCheck.tooDark => (
          'Too dark',
          'It would look almost black, and get lost on dark pages.'
        ),
      ColorCheck.tooGray => (
          'Too gray',
          'Buttons would look like they are switched off.'
        ),
    };
    return Semantics(
      liveRegion: true,
      child: Container(
        // the same height for every answer, so nothing jumps under the finger
        constraints: const BoxConstraints(minHeight: 76),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
        decoration: BoxDecoration(
          color: good ? c.successTint : c.paleFill,
          borderRadius: BorderRadius.circular(16),
        ),
        child: Row(
          children: [
            Icon(good ? Icons.check_circle_rounded : Icons.info_rounded,
                color: good ? c.success : c.error, size: 24),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(title,
                      style: GoogleFonts.figtree(
                          fontSize: 15,
                          fontWeight: FontWeight.w700,
                          color: c.text)),
                  const SizedBox(height: 2),
                  Text(text,
                      style: GoogleFonts.figtree(
                          fontSize: 13, height: 1.3, color: c.textSoft)),
                ],
              ),
            ),
            if (!good)
              TextButton(
                onPressed: onFix,
                child: Text('Fix it',
                    style: GoogleFonts.figtree(
                        fontSize: 14,
                        fontWeight: FontWeight.w700,
                        color: c.accent)),
              ),
          ],
        ),
      ),
    );
  }
}

/// A small piece of the app in the colour being tried.
class _Look extends StatelessWidget {
  final AppColors colors;
  const _Look(this.colors);

  @override
  Widget build(BuildContext context) => Theme(
        data: Theme.of(context).copyWith(extensions: [colors]),
        child: ExcludeSemantics(
          child: IgnorePointer(
            child: Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: colors.page,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: context.colors.fieldBorder),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(colors.isDark ? 'Dark mode' : 'Light mode',
                      style: GoogleFonts.breeSerif(
                          fontSize: 15, color: colors.text)),
                  const SizedBox(height: 8),
                  Container(
                    width: double.infinity,
                    padding:
                        const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
                    decoration: BoxDecoration(
                      color: colors.pinkTint,
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Text('Fantasy',
                        style: GoogleFonts.figtree(
                            fontSize: 13,
                            fontWeight: FontWeight.w600,
                            color: colors.accent)),
                  ),
                  const SizedBox(height: 10),
                  GradientButton(label: 'Read', onPressed: () {}),
                ],
              ),
            ),
          ),
        ),
      );
}
