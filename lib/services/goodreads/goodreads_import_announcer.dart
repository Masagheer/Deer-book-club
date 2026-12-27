import 'dart:async';

import 'package:flutter/material.dart';
import 'package:deer_bookclub_app/models/goodreads_book.dart';
import 'package:deer_bookclub_app/screens/Onboarding/goodreads/goodreads_flow.dart';
import 'package:deer_bookclub_app/widgets/popups/bottom_sheet_popup.dart';
import 'goodreads_import_controller.dart';

/// Shows a popup, on top of any page, when a Goodreads import that was left
/// running in the background is done.
class GoodreadsImportAnnouncer {
  GoodreadsImportAnnouncer._();
  static final instance = GoodreadsImportAnnouncer._();

  final _ctrl = GoodreadsImportController.instance;
  GlobalKey<NavigatorState>? _navigatorKey;
  bool _busy = false; // a popup is open or about to open

  /// Call once in main().
  void init(GlobalKey<NavigatorState> navigatorKey) {
    _navigatorKey = navigatorKey;
    _ctrl.removeListener(_check);
    _ctrl.addListener(_check);
  }

  /// The home page opened: continue an import that was cut off when the app was
  /// closed, and show a result that was waiting for this account.
  Future<void> homeOpened() async {
    await _ctrl.resumeBackgroundImport();
    _check();
  }

  void _check() {
    if (_busy || !_ctrl.hasUnannouncedResult) return;
    _busy = true;
    unawaited(_announce());
  }

  Future<void> _announce() async {
    // Let a page change that is under way finish first.
    await Future<void>.delayed(const Duration(milliseconds: 600));
    final navigator = _navigatorKey?.currentState;
    if (navigator == null || !navigator.mounted || !_ctrl.hasUnannouncedResult) {
      _busy = false;
      return;
    }

    FocusManager.instance.primaryFocus?.unfocus();
    var answered = false;
    void answer([VoidCallback? next]) {
      answered = true;
      _ctrl.leaveBackground();
      navigator.pop(); // the popup
      next?.call();
    }

    await (_ctrl.phase == ImportPhase.failed
        ? _showFailed(navigator, answer)
        : _showReady(navigator, answer));

    _busy = false;
    // The page under the popup was replaced, which closed it unanswered.
    if (!answered) _check();
  }

  Future<void> _showReady(
      NavigatorState navigator, void Function([VoidCallback?]) answer) {
    final count = _ctrl.selectedCount;
    final nothingNew = count == 0;
    return SuccessBottomSheetPopup(
      navigator.context,
      title: nothingNew ? 'You\'re all caught up' : 'We got your books!',
      paragraph: nothingNew
          ? 'Every book in this file is already in your library.'
          : '$count ${count == 1 ? 'book' : 'books'} from Goodreads '
              '${count == 1 ? 'is' : 'are'} ready. Review them now, or later from your account settings.',
      buttonText: nothingNew ? 'See the books' : 'Review your books',
      onPressed: () => answer(() => openGoodreadsReview(navigator)),
      secondaryButtonText: nothingNew ? 'Close' : 'Maybe later',
      onSecondaryPressed: answer,
      showCloseButton: true,
      dismissOnOutsideTap: true,
      onDismissed: answer,
    );
  }

  Future<void> _showFailed(
      NavigatorState navigator, void Function([VoidCallback?]) answer) {
    final error = _ctrl.error!;
    return SuccessBottomSheetPopup(
      navigator.context,
      icon: Icons.priority_high_rounded,
      title: error.kind == ImportErrorKind.noEligible
          ? 'No books to import'
          : 'Import stopped',
      paragraph: error.message,
      buttonText: 'Try again',
      onPressed: () =>
          answer(() => openGoodreadsImport(navigator.context)),
      secondaryButtonText: 'Not now',
      onSecondaryPressed: answer,
      showCloseButton: true,
      dismissOnOutsideTap: true,
      onDismissed: answer,
    );
  }
}
