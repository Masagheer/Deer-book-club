import 'package:flutter/material.dart';
import 'package:deer_bookclub_app/models/club_draft.dart';
import 'package:deer_bookclub_app/widgets/bookclub/add_members_panel.dart';
import 'package:deer_bookclub_app/widgets/layout/step_page.dart';
import 'create_club_flow.dart';

/// Create a bookclub, last step: add people by username.
class ClubMembersPage extends StatelessWidget {
  final ClubDraft draft;
  const ClubMembersPage({super.key, required this.draft});

  @override
  Widget build(BuildContext context) {
    void next() => openNextClubStep(context, draft, ClubStep.members);
    return StepPage(
      eyebrow: 'Add members',
      title: 'Know someone on the app?',
      subtitle: AddMembersPanel.explanation,
      step: draft.number(ClubStep.members),
      total: draft.total,
      buttonLabel: 'Finish',
      onButton: next,
      onSkip: next,
      children: [AddMembersPanel(clubId: draft.id!)],
    );
  }
}
