import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:deer_bookclub_app/screens/epub/reader/saved/save_copy_sheet.dart';
import 'package:deer_bookclub_app/screens/epub/reader/saved/saved_copy_service.dart';

import 'book_completion_service.dart';
import 'rating_page.dart';

class CompletionPrompts {
  /// For books that just completed: ask for a rating (finishers only),
  /// then offer to save a copy. Each is asked once per book on this phone.
  static Future<void> run({
    required BuildContext context,
    required List<PastBook> books,
    required bool Function() stillMounted,
  }) async {
    if (BookCompletionService.myId == null) return;
    final prefs = await SharedPreferences.getInstance();

    for (final past in books.take(3)) {
      if (past.source != 'app' || past.cleaned) continue;
      final id = past.book.id!;

      final askedRating = prefs.getBool('rating_asked_$id') ?? false;
      final askedSave = prefs.getBool('save_asked_$id') ?? false;

      if (!askedRating && await BookCompletionService.iFinished(id)) {
        await prefs.setBool('rating_asked_$id', true);
        if (await BookCompletionService.myRating(id) == null) {
          if (!stillMounted()) return;
          // ignore: use_build_context_synchronously
          await showRatingPage(context, past.book);
        }
      }

      if (!askedSave && past.canSaveCopy) {
        await prefs.setBool('save_asked_$id', true);
        if (!await SavedCopyService.isSaved(id)) {
          if (!stillMounted()) return;
          // ignore: use_build_context_synchronously
          await showSaveCopySheet(context, past.book);
        }
      }
    }
  }
}