import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:deer_bookclub_app/models/goodreads_book.dart';
import 'package:deer_bookclub_app/screens/Auth/auth_widgets.dart'; // AuthTextField
import 'package:deer_bookclub_app/screens/Onboarding/goodreads/goodreads_profile_page.dart'
    show showGoodreadsProfileHelpSheet;
import 'package:deer_bookclub_app/widgets/goodreads/gr_widgets.dart';
import 'package:deer_bookclub_app/widgets/layout/step_page.dart' show showNote;
import 'package:deer_bookclub_app/widgets/theme/app_colors.dart';

/// Where the Goodreads profile link is pasted. Used in onboarding and in the
/// account settings.
class GoodreadsLinkField extends StatefulWidget {
  final TextEditingController controller;
  final String? error;
  final VoidCallback onChanged;
  final VoidCallback? onSubmitted;
  const GoodreadsLinkField({
    super.key,
    required this.controller,
    this.error,
    required this.onChanged,
    this.onSubmitted,
  });

  static const invalidMessage =
      'That doesn\'t look like a Goodreads profile link. Tap "How do I find my link?" for help.';

  @override
  State<GoodreadsLinkField> createState() => _GoodreadsLinkFieldState();
}

class _GoodreadsLinkFieldState extends State<GoodreadsLinkField> {
  final _focus = FocusNode();

  @override
  void dispose() {
    _focus.dispose();
    super.dispose();
  }

  void _setText(String t) {
    widget.controller.value = TextEditingValue(
      text: t,
      selection: TextSelection.collapsed(offset: t.length),
    );
  }

  /// A pasted share message ("Check out my profile on Goodreads! https://...")
  /// is cut down to just the link, so the user never has to edit it.
  void _typed(String text) {
    final link = GoodreadsUrl.extract(text);
    if (link != null && text.contains(RegExp(r'\s')) && text.trim() != link) {
      _setText(link);
    }
    widget.onChanged();
  }

  Future<void> _paste() async {
    final data = await Clipboard.getData(Clipboard.kTextPlain);
    if (!mounted) return;
    final text = data?.text?.trim() ?? '';
    if (text.isEmpty) {
      showNote(context, 'Nothing to paste yet. Copy your Goodreads link first.');
      return;
    }
    _setText(GoodreadsUrl.extract(text) ?? text);
    widget.onChanged();
  }

  @override
  Widget build(BuildContext context) {
    final valid = GoodreadsUrl.extract(widget.controller.text) != null;
    return TintCard(
      plain: true,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          AuthTextField(
            label: 'Goodreads profile link',
            hint: 'Paste your link here',
            controller: widget.controller,
            focusNode: _focus,
            keyboardType: TextInputType.url,
            textInputAction: TextInputAction.done,
            verticalPadding: 14,
            errorText: widget.error,
            success: valid && widget.error == null,
            footer: valid
                ? Row(
                    key: const ValueKey('link-ok'),
                    children: [
                      Icon(Icons.check_rounded,
                          size: 16, color: context.colors.success),
                      const SizedBox(width: 6),
                      Text('Link looks good',
                          style: GoogleFonts.figtree(
                              fontSize: 12.5, color: context.colors.success)),
                    ],
                  )
                : null,
            onChanged: _typed,
            onSubmitted: (_) => widget.onSubmitted?.call(),
          ),
          const SizedBox(height: 4),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Flexible(
                child: TextLink('Paste from clipboard',
                    center: false, onTap: _paste),
              ),
              Flexible(
                child: TextLink('How do I find my link?',
                    center: false,
                    onTap: () => showGoodreadsProfileHelpSheet(context)),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
