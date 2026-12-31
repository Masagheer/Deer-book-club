import 'package:flutter/material.dart';

import 'package:deer_bookclub_app/screens/Auth/auth_widgets.dart';
import 'package:deer_bookclub_app/services/share_passes.dart';
import 'package:deer_bookclub_app/services/social_links.dart';
import 'package:deer_bookclub_app/widgets/Fields/custom_input_field.dart';
import 'package:deer_bookclub_app/widgets/cards/option_card.dart';
import 'package:deer_bookclub_app/widgets/layout/step_page.dart';

/// What whoever adds a book chose: a [link] for members to get their own copy,
/// or null to share the file: they confirmed they may, or used their [pass].
class BookSource {
  final String? link;
  final bool pass;
  const BookSource.ownCopies(String this.link) : pass = false;
  const BookSource.shared({this.pass = false}) : link = null;

  bool get isShared => link == null;
}

/// Asked after picking the club's next book, and later from its edit page: how
/// do members get it? Closes with a BookSource.
class BookSourcePage extends StatefulWidget {
  final bool shared;
  final String link;
  final String buttonLabel;

  /// They may share any document, so there is nothing to confirm.
  final SharePass pass;
  const BookSourcePage({
    super.key,
    this.shared = false,
    this.link = '',
    this.buttonLabel = 'Add the book',
    this.pass = SharePass.none,
  });

  @override
  State<BookSourcePage> createState() => _BookSourcePageState();
}

class _BookSourcePageState extends State<BookSourcePage> {
  late final _link = TextEditingController(text: widget.link)
    ..addListener(() => setState(() {}));
  late bool _shared = widget.shared;
  bool _confirmed = false; // asked again every time

  @override
  void dispose() {
    _link.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final link = SocialLinks.normalize(_link.text);
    final any = widget.pass.works;
    final BookSource? result = _shared
        ? any
            ? const BookSource.shared(pass: true)
            : (_confirmed ? const BookSource.shared() : null)
        : (link == null ? null : BookSource.ownCopies(link));
    return StepPage(
      title: 'How do members get it?',
      subtitle: any
          ? 'Everyone brings their own copy, or you share yours. You can share '
              'any document.'
          : 'Most books can\'t be passed on to others, so everyone brings '
              'their own copy. Free books can be shared.',
      buttonLabel: widget.buttonLabel,
      onButton: result == null ? null : () => Navigator.pop(context, result),
      children: [
        OptionCard(
          leading: const IconTile(icon: Icons.person_outline_rounded),
          title: 'Everyone adds their own',
          subtitle: 'Your file stays yours. Members follow your link and add '
              'their own EPUB',
          selected: !_shared,
          onTap: () => setState(() => _shared = false),
        ),
        const SizedBox(height: 12),
        OptionCard(
          leading: const IconTile(icon: Icons.groups_outlined),
          title: 'Share my file',
          subtitle: any
              ? 'Members can read right away, without their own copy'
              : 'Only for books that are free to share. Members can read '
                  'right away',
          selected: _shared,
          onTap: () => setState(() => _shared = true),
        ),
        const SizedBox(height: 20),
        if (_shared && any)
          InfoNote(
            icon: Icons.verified_outlined,
            title: widget.pass.endsAt == null
                ? 'You can share any document'
                : 'You can share any document ${widget.pass.line.replaceFirst('U', 'u')}',
            body: 'The Deer Bookclub team turned this on for you. You are '
                'responsible for what you share.',
          )
        else if (_shared) ...[
          const InfoNote(
            icon: Icons.public_rounded,
            title: 'Which books are free to share?',
            body: 'Old classics whose copyright has ended, and books whose '
                'writer or publisher allows it. Buying a book doesn\'t give '
                'you the right to share it.',
          ),
          const SizedBox(height: 8),
          AnimatedCheckRow(
            value: _confirmed,
            label: 'I\'m allowed to share this book',
            onChanged: (v) => setState(() => _confirmed = v),
          ),
        ] else ...[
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
            body: 'It has to be a place that is allowed to, and without a shop '
                'lock (DRM). Kindle books don\'t work.',
          ),
        ],
      ],
    );
  }
}
