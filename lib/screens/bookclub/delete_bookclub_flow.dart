import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'package:deer_bookclub_app/services/local_storage_service.dart';
import 'package:deer_bookclub_app/services/network_guard.dart';
import 'package:deer_bookclub_app/widgets/popups/bookclub_popup.dart';

import 'bookclubs_page.dart';

/// Shows the confirmation popup, deletes the bookclub, then lands on the
/// bookclubs page. Works from any page.
void showDeleteBookclubFlow({
  required BuildContext context,
  required String bookclubId,
  required String imageUrl,
}) {
  final pageContext = context; // the page, not the popup
  bool deleting = false;

  showModalBottomSheet(
    context: context,
    backgroundColor: Colors.transparent,
    isScrollControlled: true,
    builder: (sheetContext) {
      return BookclubLeavePopup(
        imageUrl: imageUrl,
        question: "Are you sure you wanna delete this bookclub?",
        firstButtonText: "Delete Bookclub",
        secondButtonText: "Cancel",
        firstButtonOnPressed: () async {
          if (deleting) return;
          deleting = true;

          Navigator.pop(sheetContext);
          showDialog(
            context: pageContext,
            barrierDismissible: false,
            builder: (_) => const PopScope(
              canPop: false,
              child: Center(child: CircularProgressIndicator()),
            ),
          );

          try {
            final online = await NetworkGuard.ensureOnline(
              pageContext,
              message: 'You\'re not connected to the internet.',
            );
            if (!online) throw Exception('offline');

            final response = await Supabase.instance.client.functions.invoke(
              'delete-bookclub',
              body: {'bookclubId': bookclubId},
            );
            if (response.status != 200) {
              throw Exception(
                  response.data?['error'] ?? 'Failed to delete bookclub');
            }

            await LocalStorageService().deleteBookclub(bookclubId);

            if (!pageContext.mounted) return;
            Navigator.of(pageContext, rootNavigator: true).pushAndRemoveUntil(
              MaterialPageRoute(builder: (_) => BookclubPage()),
              (route) => route.isFirst,
            );
          } catch (error) {
            debugPrint('failed to delete bookclub because of $error');
            if (pageContext.mounted) {
              Navigator.of(pageContext, rootNavigator: true).pop(); // spinner
              ScaffoldMessenger.of(pageContext).showSnackBar(
                const SnackBar(content: Text('Could not delete the bookclub.')),
              );
            }
          }
        },
        secondButtonOnPressed: () => Navigator.pop(sheetContext),
      );
    },
  );
}