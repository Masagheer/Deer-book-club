import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../comments/comment_service.dart';

/// Someone who finished a chapter and opened its chat.
class ChapterJoin {
  final int at; // the chapter's last character, in the club's text
  final String userId;
  final String name;
  final String? avatar;
  final DateTime joinedAt;

  const ChapterJoin({
    required this.at,
    required this.userId,
    required this.name,
    required this.avatar,
    required this.joinedAt,
  });

  bool get mine => userId == CommentService.myId;

  static SupabaseClient get _db => Supabase.instance.client;

  static Future<List<ChapterJoin>> _named(
    List<Map<String, dynamic>> rows,
  ) async {
    final people = await CommentService.people([
      for (final r in rows) r['user_id'] as String,
    ]);
    return [
      for (final r in rows)
        ChapterJoin(
          at: r['at_char'] as int,
          userId: r['user_id'] as String,
          name: people[r['user_id']]?.name ?? 'Reader',
          avatar: people[r['user_id']]?.avatar,
          joinedAt: DateTime.parse(r['joined_at'] as String).toLocal(),
        ),
    ];
  }

  /// Null when it can't be loaded; the chats work without.
  static Future<List<ChapterJoin>?> load(String bookId) async {
    try {
      final rows = await _db
          .from('chapter_joins')
          .select('at_char, user_id, joined_at')
          .eq('book_id', bookId)
          .order('joined_at', ascending: true);
      return await _named(List<Map<String, dynamic>>.from(rows));
    } catch (e) {
      debugPrint('CHAPTER JOINS ERROR: $e');
      return null;
    }
  }

  static Future<void> add(String bookId, int at) async {
    try {
      await _db
          .from('chapter_joins')
          .upsert(
            {'book_id': bookId, 'at_char': at, 'user_id': CommentService.myId},
            onConflict: 'book_id,at_char,user_id',
            ignoreDuplicates: true,
          );
    } catch (e) {
      debugPrint('CHAPTER JOIN ERROR: $e');
    }
  }

  /// Fires when someone else opens a chapter's chat for the first time.
  static RealtimeChannel watch(
    String bookId,
    void Function(ChapterJoin) onJoin,
  ) => _db
      .channel('chapter-joins-$bookId')
      .onPostgresChanges(
        event: PostgresChangeEvent.insert,
        schema: 'public',
        table: 'chapter_joins',
        filter: PostgresChangeFilter(
          type: PostgresChangeFilterType.eq,
          column: 'book_id',
          value: bookId,
        ),
        callback: (change) async {
          final join = (await _named([change.newRecord])).single;
          if (!join.mine) onJoin(join);
        },
      )
      .subscribe();
}
