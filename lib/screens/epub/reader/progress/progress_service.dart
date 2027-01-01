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

  /// Puts my progress back to an earlier point, or forward again with
  /// [finishedAt] as it was. False when the club's book is closed, which
  /// leaves everything as it is.
  static Future<bool> move({
    required String bookId,
    required double progress,
    DateTime? finishedAt,
  }) async {
    final rows = await _db
        .from('bookclub_book_progress')
        .update({
          'progress': progress.clamp(0.0, 1.0),
          'finished_at': finishedAt?.toUtc().toIso8601String(),
          'updated_at': DateTime.now().toUtc().toIso8601String(),
        })
        .eq('bookclub_book_id', bookId)
        .eq('user_id', _db.auth.currentUser!.id)
        .select('progress')
        .timeout(const Duration(seconds: 10));
    if (rows.isEmpty) return false;
    return ((rows.first['progress'] as num) - progress).abs() < 0.0001;
  }
}