import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'comment_models.dart';


class CommentService {
  static SupabaseClient get _db => Supabase.instance.client;
  static String? get myId => _db.auth.currentUser?.id;
  /// Set by the reader so new threads can store where they are in the book.
  static int totalChars = 0;

  static const String mediaBucket = 'comment-media';
  static const String stickerBucket = 'bookclub-stickers';
  static const int maxUploadBytes = 8 * 1024 * 1024;
  static const int maxStickerBytes = 2 * 1024 * 1024;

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
        afterChapter: CommentThread.endsChapter(
          m['start_char'] as int,
          m['end_char'] as int,
          (m['quote'] as String?) ?? '',
        ),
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
          'book_position':
              totalChars > 0 ? (start / totalChars).clamp(0.0, 1.0) : null,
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
      afterChapter: CommentThread.endsChapter(start, end, quote),
    );
  }

  // ---- comments ----

  static Future<List<ReaderComment>> loadComments(String threadId) async =>
      [for (final (_, c) in await _comments([threadId])) c];

  /// The comments of several threads at once, by thread.
  static Future<Map<String, List<ReaderComment>>> loadCommentsOf(
    List<String> threadIds,
  ) async {
    final out = {for (final id in threadIds) id: <ReaderComment>[]};
    for (final (thread, c) in await _comments(threadIds)) {
      out[thread]?.add(c);
    }
    return out;
  }

  static Future<List<(String, ReaderComment)>> _comments(
    List<String> threadIds,
  ) async {
    final rows = await _db
        .from('comments')
        .select(
            'id, thread_id, parent_id, user_id, body, media_url, media_type, created_at, comment_likes(user_id)')
        .inFilter('thread_id', threadIds)
        // one answer holds 1000 rows at most: then the oldest are left out
        .order('created_at', ascending: false);

    final list = (rows as List)
        .map((r) => Map<String, dynamic>.from(r as Map))
        .toList();

    await _ensureProfiles(list.map((m) => m['user_id']).whereType<String>());

    final me = myId;
    final comments = list.map((m) {
      final likes = (m['comment_likes'] as List?) ?? const [];
      // null once the person who wrote it has deleted their account
      final uid = m['user_id'] as String?;
      final profile = _profiles[uid];
      return (
        (m['thread_id'] as String?) ?? '',
        ReaderComment(
        id: m['id'] as String,
        parentId: m['parent_id'] as String?,
        userId: uid ?? '',
        body: (m['body'] as String?) ?? '',
        mediaUrl: m['media_url'] as String?,
        mediaType: m['media_type'] as String?,
        createdAt: DateTime.parse(m['created_at'] as String).toLocal(),
        name: profile?.name ?? (uid == null ? 'Deleted account' : 'Reader'),
        avatar: profile?.avatar,
        likes: likes.length,
        likedByMe: likes.any((l) => (l as Map)['user_id'] == me),
        ),
      );
    }).toList();
    return comments..sort((a, b) => a.$2.createdAt.compareTo(b.$2.createdAt));
  }

  static Future<void> addComment({
    required String threadId,
    required String bookId,
    required String body,
    String? parentId,
    String? mediaUrl,
    String? mediaType,
  }) async {
    await _db.from('comments').insert({
      'thread_id': threadId,
      'book_id': bookId,
      'parent_id': parentId,
      'user_id': myId,
      'body': body,
      'media_url': mediaUrl,
      'media_type': mediaType,
    });
  }

  static String? _mediaPath(String? url) {
    if (url == null) return null;
    const marker = '/$mediaBucket/';
    final i = url.indexOf(marker);
    if (i == -1) return null; // links, GIPHY and stickers aren't ours
    return Uri.decodeComponent(
      url.substring(i + marker.length).split('?').first,
    );
  }

  static Future<void> deleteComment(String id, {String? mediaUrl}) async {
    final res = await _db.functions.invoke(
      'delete-comment',
      body: {'commentId': id},
    );
    if (res.status != 200) {
      throw Exception(res.data?['error'] ?? 'Could not delete the comment');
    }
  }

  // static Future<void> deleteComment(String id, {String? mediaUrl}) async {
  //   // collect the pictures first: deleting a comment also deletes its replies
  //   final urls = <String?>[mediaUrl];
  //   try {
  //     final replies = await _db
  //         .from('comments')
  //         .select('media_url')
  //         .eq('parent_id', id);
  //     for (final r in replies as List) {
  //       urls.add((r as Map)['media_url'] as String?);
  //     }
  //   } catch (e) {
  //     debugPrint('REPLY MEDIA LOOKUP ERROR: $e');
  //   }

  //   await _db.from('comments').delete().eq('id', id);

  //   final paths = urls.map(_mediaPath).whereType<String>().toList();
  //   if (paths.isEmpty) return;

  //   try {
  //     final removed = await _db.storage.from(mediaBucket).remove(paths);
  //     debugPrint('COMMENT MEDIA REMOVED: ${removed.length} of ${paths.length}');
  //   } catch (e) {
  //     debugPrint('MEDIA CLEANUP ERROR: $e');
  //   }
  // }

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

  // ---- pictures ----

  static String _mime(String ext) {
    switch (ext) {
      case 'gif':
        return 'image/gif';
      case 'png':
        return 'image/png';
      case 'webp':
        return 'image/webp';
      default:
        return 'image/jpeg';
    }
  }

  /// Uploads a picture from the gallery and returns its public link.
  static Future<String> uploadMedia({
    required String bookclubId,
    required File file,
    required String ext,
  }) async {
    final bytes = await file.readAsBytes();
    if (bytes.length > maxUploadBytes) {
      throw Exception('That file is too big (max 8 MB).');
    }
    final path =
        '$bookclubId/$myId/${DateTime.now().microsecondsSinceEpoch}.$ext';
    await _db.storage.from(mediaBucket).uploadBinary(
          path,
          bytes,
          fileOptions: FileOptions(
            contentType: _mime(ext),
            cacheControl: '604800', // a week: these files never change
          ),
        );
    return _db.storage.from(mediaBucket).getPublicUrl(path);
  }

  // ---- stickers ----

  static Future<bool> isAdmin(String bookclubId) async {
    try {
      final row = await _db
          .from('bookclub_members')
          .select('role')
          .eq('bookclub_id', bookclubId)
          .eq('user_id', myId!)
          .eq('status', 'active')
          .maybeSingle();
      final role = row?['role'] as String?;
      return role == 'owner' || role == 'admin';
    } catch (_) {
      return false;
    }
  }

  static Future<List<Sticker>> loadStickers(String bookclubId) async {
    final rows = await _db
        .from('stickers')
        .select('id, url, path')
        .eq('bookclub_id', bookclubId)
        .order('created_at', ascending: true);
    return (rows as List).map((r) {
      final m = Map<String, dynamic>.from(r as Map);
      return Sticker(
        id: m['id'] as String,
        url: m['url'] as String,
        path: m['path'] as String,
      );
    }).toList();
  }

  static Future<void> addSticker({
    required String bookclubId,
    required File file,
    required String ext,
  }) async {
    final bytes = await file.readAsBytes();
    if (bytes.length > maxStickerBytes) {
      throw Exception('Stickers must be under 2 MB.');
    }
    final path = '$bookclubId/${DateTime.now().microsecondsSinceEpoch}.$ext';
    await _db.storage.from(stickerBucket).uploadBinary(
          path,
          bytes,
          fileOptions: FileOptions(
            contentType: _mime(ext),
            cacheControl: '604800', // a week: these files never change
          ),
        );
    final url = _db.storage.from(stickerBucket).getPublicUrl(path);
    await _db.from('stickers').insert({
      'bookclub_id': bookclubId,
      'path': path,
      'url': url,
      'created_by': myId,
    });
  }

  static Future<void> deleteSticker(Sticker s) async {
    final removed = await _db.storage.from(stickerBucket).remove([s.path]);
    if (removed.isEmpty) {
      throw Exception('The sticker file could not be deleted.');
    }
    await _db.from('stickers').delete().eq('id', s.id);
  }

  // static Future<void> deleteSticker(Sticker s) async {
  //   await _db.from('stickers').delete().eq('id', s.id);
  //   try {
  //     await _db.storage.from(stickerBucket).remove([s.path]);
  //   } catch (e) {
  //     debugPrint('STICKER FILE CLEANUP ERROR: $e');
  //   }
  // }

  // ---- profiles (names + pictures) ----

  static Future<Map<String, ({String name, String? avatar})>> people(
    Iterable<String> ids,
  ) async {
    await _ensureProfiles(ids);
    return _profiles;
  }

  static Future<void> _ensureProfiles(Iterable<String> ids) async {
    final missing =
        ids.where((i) => !_profiles.containsKey(i)).toSet().toList();

    if (missing.isEmpty) return;

    try {
      // one request for everyone in the thread
      final rows =
          await _db.rpc('get_profiles_basic', params: {'p_ids': missing});
      for (final row in rows as List) {
        final m = Map<String, dynamic>.from(row as Map);
        _profiles[m['id'] as String] = (
          name: (m['username'] as String?) ?? 'Reader',
          avatar: m['avatar_url'] as String?,
        );
      }
    } catch (e) {
      debugPrint('PROFILE ERROR: $e'); // not cached, so it retries later
    }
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

  /// Fires when someone answers a comment of mine in this book. The database
  /// writes that notification, and already leaves out people I blocked.
  static RealtimeChannel? watchReplies(
    String bookId,
    void Function(ReaderReply) onReply,
  ) {
    final me = myId;
    if (me == null) return null;
    return _db
        .channel('book-replies-$bookId')
        .onPostgresChanges(
          event: PostgresChangeEvent.insert,
          schema: 'public',
          table: 'notifications',
          filter: PostgresChangeFilter(
            type: PostgresChangeFilterType.eq,
            column: 'recipient_id',
            value: me,
          ),
          callback: (change) async {
            final reply = await replyFrom(change.newRecord, bookId);
            if (reply != null) onReply(reply);
          },
        )
        .subscribe();
  }

  /// The reply a notification is about, or null when it is about something
  /// else or another book.
  static Future<ReaderReply?> replyFrom(
    Map<String, dynamic> row,
    String bookId,
  ) async {
    final thread = row['thread_id'] as String?;
    final comment = row['comment_id'] as String?;
    if (row['type'] != 'book_reply' ||
        row['book_id'] != bookId ||
        thread == null ||
        comment == null) {
      return null;
    }
    final sender = row['sender_id'] as String?;
    if (sender != null) await _ensureProfiles([sender]);
    final profile = _profiles[sender];
    return ReaderReply(
      id: row['id'] as String,
      threadId: thread,
      commentId: comment,
      name: profile?.name ?? 'Someone',
      avatar: profile?.avatar,
      text: ((row['comment_text'] as String?) ?? '').trim(),
    );
  }

  /// Seen in the reader, so it no longer counts as new in Notifications.
  static Future<void> markRepliesRead(List<String> ids) async {
    try {
      await _db
          .from('notifications')
          .update({'is_read': true}).inFilter('id', ids);
    } catch (e) {
      debugPrint('REPLY READ ERROR: $e');
    }
  }

  static Future<void> stopWatching(RealtimeChannel? channel) async {
    if (channel != null) await _db.removeChannel(channel);
  }
}