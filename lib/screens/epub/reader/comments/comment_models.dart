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
    required this.createdAt,
    required this.name,
    required this.avatar,
    required this.likes,
    required this.likedByMe,
  });
}