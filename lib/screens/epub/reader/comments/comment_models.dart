class CommentThread {
  final String id;
  final int start; // character range in the whole book: [start, end)
  final int end;
  final String quote;
  final String createdBy;
  final int count; // comments + replies
  final bool afterChapter; // the chat for who finished the chapter it ends

  const CommentThread({
    required this.id,
    required this.start,
    required this.end,
    required this.quote,
    required this.createdBy,
    required this.count,
    this.afterChapter = false,
  });

  /// How that chat is saved: no passage, and no length.
  static bool endsChapter(int start, int end, String quote) =>
      start == end && quote.trim().isEmpty;

  /// Written in the chat, without choosing a passage. It belongs to the last
  /// paragraph of the writer's page, but the book itself doesn't show it.
  bool get chatOnly => quote.trim().isEmpty;

  CommentThread withCount(int c) => CommentThread(
        id: id,
        start: start,
        end: end,
        quote: quote,
        createdBy: createdBy,
        count: c,
        afterChapter: afterChapter,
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