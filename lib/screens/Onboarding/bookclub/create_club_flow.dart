import 'package:flutter/material.dart';
import 'package:deer_bookclub_app/models/club_draft.dart';
import 'package:deer_bookclub_app/widgets/layout/step_page.dart';
import 'package:deer_bookclub_app/widgets/transitions/slide_route.dart';
import 'club_access_page.dart';
import 'club_basics_page.dart';
import 'club_discovery_page.dart';
import 'club_link_page.dart';
import 'club_members_page.dart';
import 'club_past_books_page.dart';
import 'club_ready_page.dart';
import 'club_rules_page.dart';
import 'club_socials_page.dart';

Widget _pageFor(ClubStep step, ClubDraft draft) => switch (step) {
      ClubStep.basics => ClubBasicsPage(draft: draft),
      ClubStep.socials => ClubSocialsPage(draft: draft),
      ClubStep.access => ClubAccessPage(draft: draft),
      ClubStep.discovery => ClubDiscoveryPage(draft: draft),
      ClubStep.rules => ClubRulesPage(draft: draft),
      ClubStep.pastBooks => ClubPastBooksPage(draft: draft),
      ClubStep.link => ClubLinkPage(draft: draft),
      ClubStep.members => ClubMembersPage(draft: draft),
    };

/// "Create a bookclub" from inside the app: the same steps as in onboarding.
/// The club is saved from step 1 on, so leaving halfway keeps it (private) and
/// says where it is. Returns true when there is a new club to show.
Future<bool> openCreateClub(BuildContext context) async {
  final draft = ClubDraft();
  await Navigator.push(
      context, SlideRoute(page: ClubBasicsPage(draft: draft)));
  if (draft.id == null) return false;
  if (!draft.finished && context.mounted) {
    showNote(context,
        '${draft.name} is saved in your bookclubs as private. Finish setting it up in its settings.');
  }
  return true;
}

/// Slides in whatever comes after [current], ending on "Your bookclub is ready!".
void openNextClubStep(BuildContext context, ClubDraft draft, ClubStep current) {
  final i = draft.steps.indexOf(current) + 1;
  Navigator.push(
    context,
    SlideRoute(
      page: i < draft.steps.length
          ? _pageFor(draft.steps[i], draft)
          : ClubReadyPage(draft: draft),
    ),
  );
}
