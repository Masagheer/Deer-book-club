class CommentThread {
  final String id;
  final int start; // character range in the whole book: [start, end)
  final int end;
  final String quote;
  final String createdBy;
  final int count; // comments + replies

  const CommentThread({
    required this.id,
    required this.start,
    required this.end,
    required this.quote,
    required this.createdBy,
    required this.count,
  });

  CommentThread withCount(int c) => CommentThread(
        id: id,
        start: start,
        end: end,
        quote: quote,
        createdBy: createdBy,
        count: c,
      );
}

class ReaderComment {
  final String id;
  final String? parentId;
  final String userId;
  final String body;
  final String? mediaUrl;
  final String? mediaType; // image | gif | sticker
  final DateTime createdAt;
  final String name;
  final String? avatar;
  int likes;
  bool likedByMe;

  ReaderComment({
    required this.id,
    required this.parentId,
    required this.userId,
    required this.body,
    required this.mediaUrl,
    required this.mediaType,
    required this.createdAt,
    required this.name,
    required this.avatar,
    required this.likes,
    required this.likedByMe,
  });

  bool get hasMedia => mediaUrl != null && mediaUrl!.isNotEmpty;
}

/// Someone's answer to one of my comments, from its notification.
class ReaderReply {
  final String id; // of the notification
  final String threadId;
  final String commentId;
  final String name;
  final String? avatar;
  final String text;

  const ReaderReply({
    required this.id,
    required this.threadId,
    required this.commentId,
    required this.name,
    required this.avatar,
    required this.text,
  });

  /// In quotes, unless it only says what was sent.
  String get preview =>
      const {'', 'Sent a sticker', 'Sent a GIF', 'Sent a picture'}
              .contains(text)
          ? text
          : '“$text”';
}

class Sticker {
  final String id;
  final String url;
  final String path;
  const Sticker({required this.id, required this.url, required this.path});
}