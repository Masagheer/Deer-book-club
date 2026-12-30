import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:deer_bookclub_app/models/club_draft.dart';
import 'package:deer_bookclub_app/widgets/Fields/field_label.dart';
import 'package:deer_bookclub_app/widgets/animations/reveal.dart';
import 'package:deer_bookclub_app/widgets/cards/option_card.dart';
import 'package:deer_bookclub_app/widgets/goodreads/gr_widgets.dart';
import 'package:deer_bookclub_app/widgets/theme/brand_colors.dart';
import 'package:deer_bookclub_app/widgets/theme/app_colors.dart';

/// Private or public, and how people get in. Used in onboarding and in the
/// club's settings.
class ClubAccessEditor extends StatelessWidget {
  final ClubAccess? value; // null = nothing chosen yet
  final ValueChanged<ClubAccess> onChanged;
  const ClubAccessEditor(
      {super.key, required this.value, required this.onChanged});

  void _pick(bool isPrivate) {
    if (value?.isPrivate == isPrivate) return;
    onChanged(
        (value ?? const ClubAccess(isPrivate: true, approvalRequired: false))
            .copyWith(isPrivate: isPrivate));
  }

  void _approval(bool required) =>
      onChanged(value!.copyWith(approvalRequired: required));

  @override
  Widget build(BuildContext context) {
    final v = value;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        OptionCard(
          leading: const IconTile(icon: Icons.lock_outline_rounded),
          title: 'Private',
          subtitle:
              'Hidden from search. People only get in with your link or when you add them.',
          selected: v?.isPrivate == true,
          onTap: () => _pick(true),
        ),
        const SizedBox(height: 12),
        OptionCard(
          leading: const IconTile(icon: Icons.public_rounded),
          title: 'Public',
          subtitle:
              'Shows up in search and discovery, so new readers can find you.',
          selected: v?.isPrivate == false,
          onTap: () => _pick(false),
        ),
        Reveal(
          show: v != null,
          child: v == null
              ? const SizedBox.shrink()
              : Padding(
                  padding: const EdgeInsets.only(top: 24),
                  child: v.isPrivate ? _private(context, v) : _public(v),
                ),
        ),
      ],
    );
  }

  Widget _private(BuildContext context, ClubAccess v) => Column(
        key: const ValueKey('private'),
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const FieldLabel('Who can join with your link?'),
          const SizedBox(height: 8),
          TintCard(
            padding: const EdgeInsets.fromLTRB(16, 6, 8, 14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text('Anyone with the link can join',
                          style: GoogleFonts.figtree(
                              fontSize: 15, fontWeight: FontWeight.w600)),
                    ),
                    Switch(
                      value: !v.approvalRequired,
                      activeTrackColor: kBrandPink,
                      onChanged: (on) => _approval(!on),
                    ),
                  ],
                ),
                Text(
                  v.approvalRequired
                      ? 'People with your link send a request, and you approve each one.'
                      : 'People with your link become members right away.',
                  style: GoogleFonts.figtree(
                      fontSize: 13, height: 1.35, color: context.colors.textSoft),
                ),
              ],
            ),
          ),
        ],
      );

  Widget _public(ClubAccess v) => Column(
        key: const ValueKey('public'),
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          InfoNote(
            icon: Icons.visibility_outlined,
            title: 'Your bookclub will be public',
            body: v.approvalRequired
                ? 'Anyone on Deer Bookclub can find it, see its page and ask to join.'
                : 'Anyone on Deer Bookclub can find it, see its page and join it.',
          ),
          const SizedBox(height: 22),
          const FieldLabel('How do people join?'),
          const SizedBox(height: 8),
          OptionCard(
            leading: const IconTile(icon: Icons.meeting_room_outlined, size: 40),
            title: 'Open to everyone',
            subtitle: 'People join with one tap.',
            selected: !v.approvalRequired,
            onTap: () => _approval(false),
          ),
          const SizedBox(height: 10),
          OptionCard(
            leading: const IconTile(icon: Icons.how_to_reg_outlined, size: 40),
            title: 'Approval required',
            subtitle: 'People ask first, and you approve or deny them.',
            selected: v.approvalRequired,
            onTap: () => _approval(true),
          ),
        ],
      );
}
