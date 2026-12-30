import 'package:flutter/material.dart';

import 'package:deer_bookclub_app/services/social_links.dart';
import 'package:deer_bookclub_app/widgets/Fields/custom_input_field.dart';
import 'package:deer_bookclub_app/widgets/cards/option_card.dart';
import 'package:deer_bookclub_app/widgets/layout/step_page.dart';

/// Asked after picking the club's next book: where can members get the same
/// one? Closes with the link.
class BookLinkPage extends StatefulWidget {
  const BookLinkPage({super.key});

  @override
  State<BookLinkPage> createState() => _BookLinkPageState();
}

class _BookLinkPageState extends State<BookLinkPage> {
  final _link = TextEditingController();

  @override
  void initState() {
    super.initState();
    _link.addListener(() => setState(() {}));
  }

  @override
  void dispose() {
    _link.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final link = SocialLinks.normalize(_link.text);
    return StepPage(
      title: 'Where can members get it?',
      subtitle:
          'Your file isn\'t shared with anyone. Everyone adds their own copy, '
          'so give them a link to the same book.',
      buttonLabel: 'Add the book',
      onButton: link == null ? null : () => Navigator.pop(context, link),
      children: [
        CustomInputField(
          label: 'Link to the book',
          textController: _link,
          enableError: _link.text.trim().isNotEmpty && link == null,
          errorMessage: 'That doesn\'t look like a link',
        ),
        const SizedBox(height: 16),
        const InfoNote(
          icon: Icons.lightbulb_outline_rounded,
          title: 'Pick a place that sells or gives the EPUB file',
          body: 'It has to be a place that is allowed to, like a shop that '
              'sells EPUBs without a lock (DRM), or Project Gutenberg for '
              'classics. Kindle books don\'t work.',
        ),
      ],
    );
  }
}
