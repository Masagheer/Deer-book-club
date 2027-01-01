import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'package:deer_bookclub_app/services/reading_time_service.dart';

import 'history_models.dart';

class HistoryService {
  /// My reading days in this book, or null when they can't be reached. [now]
  /// is the session that is still going.
  static Future<HistoryData?> load(
    String bookId, {
    Map<String, dynamic>? now,
  }) async {
    try {
      // what was read just before this
      await ReadingTimeService.flush().timeout(
        const Duration(seconds: 8),
        onTimeout: () {},
      );
      final answer = await Supabase.instance.client
          .rpc('my_reading_history', params: {'p_book': bookId})
          .timeout(const Duration(seconds: 10));
      final data = HistoryData.read((answer as Map).cast<String, dynamic>());
      return HistoryData(
        entries: [...data.entries, if (now != null) HistoryEntry.read(now)],
        finishedAt: data.finishedAt,
        open: data.open,
      );
    } catch (e) {
      debugPrint('READING HISTORY ERROR: $e');
      return null;
    }
  }
}
