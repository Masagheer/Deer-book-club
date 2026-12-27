import 'package:flutter/material.dart';
import 'package:deer_bookclub_app/widgets/transitions/slide_route.dart';
import 'goodreads_intro_page.dart';
import 'goodreads_profile_page.dart';
import 'goodreads_shelf_page.dart';

export 'goodreads_profile_page.dart' show openProfileStep;

/// First page of an import opened outside onboarding. Leaving the import
/// closes everything from this page up.
const _standaloneRoute = 'goodreads-standalone';

/// Upload a Goodreads CSV from anywhere in the app (e.g. account settings).
/// Same pages as onboarding, without the steps and Skip.
void openGoodreadsImport(BuildContext context) {
  Navigator.push(
    context,
    SlideRoute(
        page: const GoodreadsIntroPage(onboarding: false),
        name: _standaloneRoute),
  );
}

/// Review imported books on top of whatever page is open.
void openGoodreadsReview(NavigatorState navigator) {
  navigator.push(SlideRoute(
      page: const GoodreadsShelfPage(onboarding: false),
      name: _standaloneRoute));
}

/// Leaves the import: on to the next step during onboarding, otherwise back to
/// the page it was opened from.
void leaveGoodreadsImport(BuildContext context, {required bool onboarding}) {
  if (onboarding) {
    openProfileStep(context);
    return;
  }
  final navigator = Navigator.of(context);
  navigator.popUntil(
      (route) => route.settings.name == _standaloneRoute || route.isFirst);
  navigator.maybePop();
}
