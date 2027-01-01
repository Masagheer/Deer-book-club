import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../comments/comment_models.dart';

/// How many messages of each conversation I've seen, kept on this phone. The
/// rest are the number on the chat button.
class ChatSeen {
  final String bookId;
  Map<String, int>? _counts; // null until it is read

  ChatSeen(this.bookId);

  String get _key => 'chat_seen_$bookId';

  /// The first time, everything up to my place counts as seen.
  Future<void> load(List<CommentThread> visible) async {
    if (_counts != null) return;
    final saved = (await SharedPreferences.getInstance()).getString(_key);
    if (_counts != null) return;
    if (saved == null) {
      _counts = {};
      return mark(visible);
    }
    _counts = (jsonDecode(saved) as Map).cast<String, int>();
  }

  bool knows(CommentThread t) => _counts?.containsKey(t.id) ?? true;

  int unread(List<CommentThread> visible) {
    final counts = _counts;
    if (counts == null) return 0;
    var n = 0;
    for (final t in visible) {
      final more = t.count - (counts[t.id] ?? 0);
      if (more > 0) n += more;
    }
    return n;
  }

  Future<void> mark(Iterable<CommentThread> threads) => _set({
    for (final t in threads)
      if (_counts?[t.id] != t.count) t.id: t.count,
  });

  /// After a message is deleted, the next new one still has to count.
  Future<void> lower(List<CommentThread> all) => _set({
    for (final t in all)
      if (t.count < (_counts?[t.id] ?? 0)) t.id: t.count,
  });

  Future<void> _set(Map<String, int> changed) async {
    final counts = _counts;
    if (counts == null || changed.isEmpty) return;
    counts.addAll(changed);
    await (await SharedPreferences.getInstance()).setString(
      _key,
      jsonEncode(counts),
    );
  }
}
