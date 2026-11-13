import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class ProgressService {
  static SupabaseClient get _db => Supabase.instance.client;

  /// My saved progress on this book (0..1), or null if none / offline.
  static Future<double?> load(String bookId) async {
    try {
      final me = _db.auth.currentUser?.id;
      if (me == null) return null;
      final row = await _db
          .from('bookclub_book_progress')
          .select('progress')
          .eq('bookclub_book_id', bookId)
          .eq('user_id', me)
          .maybeSingle()
          .timeout(const Duration(seconds: 4));
      return (row?['progress'] as num?)?.toDouble();
    } catch (e) {
      debugPrint('PROGRESS LOAD ERROR: $e');
      return null;
    }
  }

  static Future<void> save({
    required String bookId,
    required String bookclubId,
    required double progress,
  }) async {
    final me = _db.auth.currentUser?.id;
    if (me == null) return;
    await _db.from('bookclub_book_progress').upsert(
      {
        'bookclub_book_id': bookId,
        'bookclub_id': bookclubId,
        'user_id': me,
        'progress': progress.clamp(0.0, 1.0),
        'updated_at': DateTime.now().toUtc().toIso8601String(),
      },
      onConflict: 'bookclub_book_id,user_id',
    );
  }
}