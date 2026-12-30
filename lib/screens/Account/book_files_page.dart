import 'package:flutter/material.dart';

import 'package:deer_bookclub_app/screens/epub/reader/copies/own_copies.dart';
import 'package:deer_bookclub_app/widgets/cards/option_card.dart';
import 'package:deer_bookclub_app/widgets/settings/settings_form_page.dart';

/// The switch for the whole app: does everyone bring their own EPUB? Only the
/// people who run the app can open it, and the server checks that again.
class BookFilesPage extends StatefulWidget {
  final bool ownCopies;
  const BookFilesPage({super.key, required this.ownCopies});

  @override
  State<BookFilesPage> createState() => _BookFilesPageState();
}

class _BookFilesPageState extends State<BookFilesPage> {
  late bool _own = widget.ownCopies;

  @override
  Widget build(BuildContext context) => SettingsFormPage(
        title: 'Book files',
        subtitle: 'How members get the club\'s book. This changes it for every '
            'bookclub in the app, right away.',
        changed: _own != widget.ownCopies,
        onSave: () => OwnCopiesSetting.set(_own),
        children: [
          OptionCard(
            leading: const IconTile(icon: Icons.person_outline_rounded),
            title: 'Everyone adds their own',
            subtitle: 'Members upload their own EPUB, and it has to match. '
                'The owner\'s file is never shared.',
            selected: _own,
            onTap: () => setState(() => _own = true),
          ),
          const SizedBox(height: 12),
          OptionCard(
            leading: const IconTile(icon: Icons.groups_outlined),
            title: 'The owner\'s file for everyone',
            subtitle: 'One upload, and every member reads that file. Books '
                'under copyright can get the app in trouble this way.',
            selected: !_own,
            onTap: () => setState(() => _own = false),
          ),
        ],
      );
}
