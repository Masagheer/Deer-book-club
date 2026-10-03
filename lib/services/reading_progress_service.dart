import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class ReadingProgressService {
  static Future<void> save({
    required String bookclubId,
    required String bookclubBookId,
    required double progress, // 0.0 to 1.0
  }) async {
    final user = Supabase.instance.client.auth.currentUser;
    if (user == null) return;

    try {
      await Supabase.instance.client.from('bookclub_book_progress').upsert(
        {
          'bookclub_book_id': bookclubBookId,
          'bookclub_id': bookclubId,
          'user_id': user.id,
          'progress': progress.clamp(0.0, 1.0),
          'updated_at': DateTime.now().toUtc().toIso8601String(),
        },
        onConflict: 'bookclub_book_id,user_id',
      );
    } catch (e) {
      debugPrint('ERROR SAVING PROGRESS: $e'); // offline is fine, it'll sync next time
    }
  }
}