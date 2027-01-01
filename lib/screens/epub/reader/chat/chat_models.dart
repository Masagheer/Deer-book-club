import '../comments/comment_models.dart';

/// What the chat may show now. Made again whenever the comments change.
class ChatView {
  final List<CommentThread> threads; // in the order of the book
  final int ahead; // messages past my place

  const ChatView(this.threads, this.ahead);
}

/// Where a message goes that answers nobody: the last paragraph of the page,
/// as positions in the club's text. [thread] is there when somebody already
/// wrote at that spot.
typedef ChatSpot = ({
  int page,
  int start,
  int end,
  CommentThread? thread,
  bool ahead, // past my place, while only looking
});
