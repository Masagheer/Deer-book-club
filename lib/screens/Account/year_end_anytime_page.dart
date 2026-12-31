import 'package:flutter/material.dart';

import 'package:deer_bookclub_app/services/year_end_service.dart';
import 'package:deer_bookclub_app/widgets/cards/option_card.dart';
import 'package:deer_bookclub_app/widgets/settings/settings_form_page.dart';

/// The switch for the whole app: may clubs open year-end voting in any month?
/// Only the people who run the app can open it, and the server checks that
/// again.
class YearEndAnytimePage extends StatefulWidget {
  final bool on;
  const YearEndAnytimePage({super.key, required this.on});

  @override
  State<YearEndAnytimePage> createState() => _YearEndAnytimePageState();
}

class _YearEndAnytimePageState extends State<YearEndAnytimePage> {
  late bool _on = widget.on;

  @override
  Widget build(BuildContext context) => SettingsFormPage(
        title: 'Year-end voting and recap',
        subtitle: 'When clubs can use them. This changes it for every '
            'bookclub in the app, right away.',
        changed: _on != widget.on,
        onSave: () => YearEndAnytime.set(_on),
        children: [
          OptionCard(
            leading: const IconTile(icon: Icons.all_inclusive_rounded),
            title: 'Any time, for testing',
            subtitle: 'Owners and admins open and close voting and the recap '
                'whenever they want.',
            selected: _on,
            onTap: () => setState(() => _on = true),
          ),
          const SizedBox(height: 12),
          OptionCard(
            leading: const IconTile(icon: Icons.event_outlined),
            title: 'Only in December',
            subtitle: 'Voting opens by itself every December, and the recap '
                'stays up through January.',
            selected: !_on,
            onTap: () => setState(() => _on = false),
          ),
        ],
      );
}
