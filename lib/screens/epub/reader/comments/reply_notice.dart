import 'package:flutter/material.dart';

import '../models/reader_settings.dart';
import '../widgets/drop_notice.dart';
import 'comment_models.dart';

/// Someone answered one of my comments while I'm reading.
class ReplyNotice extends StatelessWidget {
  final ReaderReply reply;
  final int page; // as shown to the reader, starting at 1
  final ReaderPalette palette;
  final VoidCallback onView;
  final VoidCallback onGone; // swiped away, or its time is up

  const ReplyNotice({
    super.key,
    required this.reply,
    required this.page,
    required this.palette,
    required this.onView,
    required this.onGone,
  });

  @override
  Widget build(BuildContext context) => DropNotice(
    avatar: reply.avatar,
    title: '${reply.name} replied to you',
    text: 'Page $page: ${reply.preview}',
    palette: palette,
    action: (label: 'View reply', onTap: onView),
    onGone: onGone,
  );
}
