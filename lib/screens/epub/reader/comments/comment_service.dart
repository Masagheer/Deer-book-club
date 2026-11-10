import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'comment_models.dart';

class CommentService {
  static SupabaseClient get _db => Supabase.instance.client;
  static String? get myId => _db.auth.currentUser?.id;

  static final Map<String, ({String name, String? avatar})> _profiles = {};

  // ---- threads ----

  static Future<List<CommentThread>> loadThreads(String bookId) async {
    final rows = await _db
        .from('comment_threads')
        .select('id, start_char, end_char, quote, created_by, comments(count)')
        .eq('book_id', bookId);

    return (rows as List).map((r) {
      final m = Map<String, dynamic>.from(r as Map);
      final c = m['comments'];
      final count = (c is List && c.isNotEmpty)
          ? ((c.first as Map)['count'] as int? ?? 0)
          : 0;
      return CommentThread(
        id: m['id'] as String,
        start: m['start_char'] as int,
        end: m['end_char'] as int,
        quote: (m['quote'] as String?) ?? '',
        createdBy: (m['created_by'] as String?) ?? '',
        count: count,
      );
    }).toList();
  }

  static Future<CommentThread> createThread({
    required String bookId,
    required String bookclubId,
    required int start,
    required int end,
    required String quote,
  }) async {
    final row = await _db
        .from('comment_threads')
        .insert({
          'book_id': bookId,
          'bookclub_id': bookclubId,
          'start_char': start,
          'end_char': end,
          'quote': quote,
          'created_by': myId,
        })
        .select('id, start_char, end_char, quote, created_by')
        .single();

    return CommentThread(
      id: row['id'] as String,
      start: row['start_char'] as int,
      end: row['end_char'] as int,
      quote: (row['quote'] as String?) ?? '',
      createdBy: (row['created_by'] as String?) ?? '',
      count: 0,
    );
  }

  // ---- comments ----

  static Future<List<ReaderComment>> loadComments(String threadId) async {
    final rows = await _db
        .from('comments')
        .select('id, parent_id, user_id, body, created_at, comment_likes(user_id)')
        .eq('thread_id', threadId)
        .order('created_at', ascending: true);

    final list = (rows as List)
        .map((r) => Map<String, dynamic>.from(r as Map))
        .toList();

    await _ensureProfiles(list.map((m) => m['user_id'] as String));

    final me = myId;
    return list.map((m) {
      final likes = (m['comment_likes'] as List?) ?? const [];
      final uid = m['user_id'] as String;
      final profile = _profiles[uid];
      return ReaderComment(
        id: m['id'] as String,
        parentId: m['parent_id'] as String?,
        userId: uid,
        body: (m['body'] as String?) ?? '',
        createdAt: DateTime.parse(m['created_at'] as String).toLocal(),
        name: profile?.name ?? 'Reader',
        avatar: profile?.avatar,
        likes: likes.length,
        likedByMe: likes.any((l) => (l as Map)['user_id'] == me),
      );
    }).toList();
  }

  static Future<void> addComment({
    required String threadId,
    required String bookId,
    required String body,
    String? parentId,
  }) async {
    await _db.from('comments').insert({
      'thread_id': threadId,
      'book_id': bookId,
      'parent_id': parentId,
      'user_id': myId,
      'body': body,
    });
  }

  static Future<void> deleteComment(String id) async {
    await _db.from('comments').delete().eq('id', id);
  }

  static Future<void> setLike(String commentId, bool like) async {
    if (like) {
      await _db.from('comment_likes').upsert({
        'comment_id': commentId,
        'user_id': myId,
      });
    } else {
      await _db
          .from('comment_likes')
          .delete()
          .eq('comment_id', commentId)
          .eq('user_id', myId!);
    }
  }

  // ---- profiles (names + pictures) ----

  static Future<void> _ensureProfiles(Iterable<String> ids) async {
    final missing =
        ids.where((i) => !_profiles.containsKey(i)).toSet().toList();

    await Future.wait(missing.map((id) async {
      try {
        final rows =
            await _db.rpc('get_public_profile', params: {'p_user_id': id});
        if ((rows as List).isNotEmpty) {
          final m = Map<String, dynamic>.from(rows.first as Map);
          _profiles[id] = (
            name: (m['username'] as String?) ?? 'Reader',
            avatar: m['avatar_url'] as String?,
          );
        }
      } catch (e) {
        debugPrint('PROFILE ERROR: $e'); // not cached, so it retries later
      }
    }));
  }

  // ---- live updates ----

  /// Fires when any comment or thread in this book changes.
  static RealtimeChannel watchBook(String bookId, VoidCallback onChange) {
    PostgresChangeFilter filter() => PostgresChangeFilter(
          type: PostgresChangeFilterType.eq,
          column: 'book_id',
          value: bookId,
        );

    return _db
        .channel('book-comments-$bookId')
        .onPostgresChanges(
          event: PostgresChangeEvent.all,
          schema: 'public',
          table: 'comments',
          filter: filter(),
          callback: (_) => onChange(),
        )
        .onPostgresChanges(
          event: PostgresChangeEvent.all,
          schema: 'public',
          table: 'comment_threads',
          filter: filter(),
          callback: (_) => onChange(),
        )
        .subscribe();
  }

  /// Fires when a comment or like in this thread changes.
  static RealtimeChannel watchThread(String threadId, VoidCallback onChange) {
    return _db
        .channel('thread-$threadId')
        .onPostgresChanges(
          event: PostgresChangeEvent.all,
          schema: 'public',
          table: 'comments',
          filter: PostgresChangeFilter(
            type: PostgresChangeFilterType.eq,
            column: 'thread_id',
            value: threadId,
          ),
          callback: (_) => onChange(),
        )
        .onPostgresChanges(
          event: PostgresChangeEvent.all,
          schema: 'public',
          table: 'comment_likes',
          callback: (_) => onChange(),
        )
        .subscribe();
  }

  static Future<void> stopWatching(RealtimeChannel? channel) async {
    if (channel != null) await _db.removeChannel(channel);
  }
}