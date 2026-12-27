import 'package:flutter/material.dart';
import 'package:deer_bookclub_app/models/club_draft.dart';
import 'package:deer_bookclub_app/widgets/bookclub/share_link_card.dart';
import 'package:deer_bookclub_app/widgets/layout/step_page.dart';
import 'create_club_flow.dart';

/// Create a bookclub: the share link.
class ClubLinkPage extends StatelessWidget {
  final ClubDraft draft;
  const ClubLinkPage({super.key, required this.draft});

  @override
  Widget build(BuildContext context) {
    void next() => openNextClubStep(context, draft, ClubStep.link);
    return StepPage(
      eyebrow: 'Invite your readers',
      title: 'Share your invitation',
      subtitle: 'Send it to your group chat, your friends or your followers.',
      step: draft.number(ClubStep.link),
      total: draft.total,
      secondaryLabel: 'Continue',
      onSecondary: next,
      onSkip: next,
      children: [
        ShareLinkCard(
          clubId: draft.id!,
          name: draft.name,
          tagline: draft.tagline,
          imageUrl: draft.imageUrl,
          access: draft.access!,
        ),
      ],
    );
  }
}
