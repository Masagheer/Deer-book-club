import 'package:flutter/foundation.dart';

import '../comments/comment_models.dart';
import 'chapter_joins.dart';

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

/// For the chat of who finished a chapter: the same sheet, which starts at
/// what was said after the chapter and has the rest of it above that.
class ChapterChat {
  final String name; // "chapter 13"
  final String heading; // "Chapter 13"
  final ValueListenable<List<ChapterJoin>> joins; // of the whole book
  final ValueListenable<ChapterJoin?> arrived; // the latest, as it happens
  final bool Function(ChapterJoin) isHere; // joined this chapter's chat

  const ChapterChat({
    required this.name,
    required this.heading,
    required this.joins,
    required this.arrived,
    required this.isHere,
  });
}
