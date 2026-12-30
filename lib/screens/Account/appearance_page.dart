import 'package:flutter/material.dart';
import 'package:deer_bookclub_app/services/app_theme.dart';
import 'package:deer_bookclub_app/widgets/cards/option_card.dart';
import 'package:deer_bookclub_app/widgets/layout/step_page.dart';

/// Light mode, dark mode, or the same as the phone. A tap changes the whole
/// app at once and is kept, so there is nothing to save.
class AppearancePage extends StatelessWidget {
  const AppearancePage({super.key});

  static const _options = [
    (
      mode: ThemeMode.light,
      icon: Icons.light_mode_outlined,
      text: 'White pages, day and night',
    ),
    (
      mode: ThemeMode.dark,
      icon: Icons.dark_mode_outlined,
      text: 'Dark pages, easier on your eyes at night',
    ),
    (
      mode: ThemeMode.system,
      icon: Icons.phone_android_rounded,
      text: 'Changes when your phone changes',
    ),
  ];

  @override
  Widget build(BuildContext context) => ValueListenableBuilder<ThemeMode>(
        valueListenable: AppTheme.mode,
        builder: (context, mode, _) => StepPage(
          title: 'Light and dark mode',
          subtitle: 'Pick how the app looks on this phone.',
          buttonLabel: 'Done',
          onButton: () => Navigator.pop(context),
          children: [
            for (final o in _options) ...[
              OptionCard(
                leading: IconTile(icon: o.icon),
                title: AppTheme.label(o.mode),
                subtitle: o.text,
                selected: mode == o.mode,
                onTap: () => AppTheme.set(o.mode),
              ),
              const SizedBox(height: 12),
            ],
          ],
        ),
      );
}
