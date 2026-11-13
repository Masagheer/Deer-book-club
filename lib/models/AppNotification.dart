class AppNotification {
  final String id;
  final String recipientId;
  final String? senderId;
  final String? bookclubId;
  final String? joinRequestId;
  final String? quote;

  final String type;
  final String title;
  final String body;

  final bool isRead;
  final DateTime createdAt;

  AppNotification({
    required this.id,
    required this.recipientId,
    this.senderId,
    this.bookclubId,
    this.joinRequestId,
    required this.type,
    required this.title,
    required this.body,
    required this.isRead,
    required this.createdAt,
    this.quote,
  });

  factory AppNotification.fromMap(Map<String, dynamic> map) {
    return AppNotification(
      id: map['id'] as String,
      recipientId: map['recipient_id'] as String,
      senderId: map['sender_id'] as String?,
      bookclubId: map['bookclub_id'] as String?,
      joinRequestId: map['join_request_id'] as String?,
      type: map['type'] as String,
      title: map['title'] as String,
      body: map['body'] as String,
      isRead: map['is_read'] as bool,
      createdAt: DateTime.parse(map['created_at'] as String),
      quote: map['quote'] as String?,
    );
  }
}
