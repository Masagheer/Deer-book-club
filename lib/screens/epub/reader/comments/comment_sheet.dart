import 'dart:async';
import 'dart:io';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:deer_bookclub_app/widgets/avatars/user_avatar.dart';

import '../models/reader_settings.dart';
import 'comment_media_picker.dart';
import 'comment_models.dart';
import 'comment_service.dart';
import 'package:deer_bookclub_app/services/safety_service.dart';
import 'package:deer_bookclub_app/widgets/popups/report_sheet.dart';
import 'package:deer_bookclub_app/services/image_cache.dart';


/// Opens the comments for a passage. Pass an existing [thread], or a
/// [draft] for a passage nobody has commented on yet. [subtitle] goes under
/// the title, and the comment with the id [newComment] is scrolled to and
/// softly marked.
Future<void> showCommentSheet({
  required BuildContext context,
  required ReaderPalette palette,
  required String bookId,
  required String bookclubId,
  CommentThread? thread,
  ({int start, int end, String quote})? draft,
  bool readOnly = false,
  List<ReaderComment>? offline,
  String? subtitle,
  String? newComment,
}) {
  return showModalBottomSheet(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    builder: (_) => _CommentSheet(
      palette: palette,
      bookId: bookId,
      bookclubId: bookclubId,
      thread: thread,
      draft: draft,
      readOnly: readOnly,
      offline: offline,
      subtitle: subtitle,
      newComment: newComment,
    ),
  );
}

class _CommentSheet extends StatefulWidget {
  final ReaderPalette palette;
  final String bookId;
  final String bookclubId;
  final CommentThread? thread;
  final ({int start, int end, String quote})? draft;
  final bool readOnly;
  final List<ReaderComment>? offline;
  final String? subtitle;
  final String? newComment;

  const _CommentSheet({
    required this.palette,
    required this.bookId,
    required this.bookclubId,
    required this.thread,
    required this.draft,
    required this.readOnly,
    required this.offline,
    this.subtitle,
    this.newComment,
  });

  @override
  State<_CommentSheet> createState() => _CommentSheetState();
}

class _CommentSheetState extends State<_CommentSheet> {
  final TextEditingController _input = TextEditingController();
  final ScrollController _scroll = ScrollController();
  final FocusNode _focus = FocusNode();

  CommentThread? _thread;
  List<ReaderComment> _comments = [];
  bool _loading = false;
  bool _sending = false;
  String? _error;
  ReaderComment? _replyingTo;
  PendingMedia? _pending;
  RealtimeChannel? _channel;
  Timer? _reload;
  final GlobalKey _newRow = GlobalKey();

  String get _quote => _thread?.quote ?? widget.draft?.quote ?? '';

  @override
  void initState() {
    super.initState();
    _thread = widget.thread;
    if (widget.offline != null) {
      // a saved copy can hold comments from someone blocked since
      final blocked = SafetyService.blockedIds.value;
      _comments = [
        for (final c in widget.offline!)
          if (!blocked.contains(c.userId)) c,
      ];
      _loading = false;
    } else if (_thread != null) {
      _loading = true;
      _load();
      _watch();
    }
  }

  @override
  void dispose() {
    _reload?.cancel();
    CommentService.stopWatching(_channel);
    _input.dispose();
    _scroll.dispose();
    _focus.dispose();
    super.dispose();
  }

  void _watch() {
    final t = _thread;
    if (t == null || _channel != null) return;
    _channel = CommentService.watchThread(t.id, () {
      _reload?.cancel();
      _reload = Timer(const Duration(milliseconds: 250), _load);
    });
  }

  Future<void> _load() async {
    if (widget.offline != null) return;
    final t = _thread;
    if (t == null) return;
    try {
      final list = await CommentService.loadComments(t.id);
      if (!mounted) return;
      final first = _loading;
      setState(() {
        _comments = list;
        _loading = false;
        _error = null;
      });
      if (first) _showNewComment();
    } catch (e) {
      debugPrint('COMMENTS LOAD ERROR: $e');
      if (!mounted) return;
      setState(() {
        _loading = false;
        _error = 'Could not load comments. Check your connection.';
      });
    }
  }

  /// Scrolls to [_CommentSheet.newComment]. Rows further down aren't built
  /// yet, so this goes one screen at a time until the row is there.
  void _showNewComment() {
    if (!_comments.any((c) => c.id == widget.newComment)) return;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || !_scroll.hasClients) return;
      final row = _newRow.currentContext;
      if (row != null) {
        Scrollable.ensureVisible(
          row,
          alignment: 0.5,
          duration: const Duration(milliseconds: 250),
          curve: Curves.easeOut,
        );
        return;
      }
      final at = _scroll.position;
      if (at.pixels >= at.maxScrollExtent) return;
      _scroll.jumpTo(
          math.min(at.pixels + at.viewportDimension, at.maxScrollExtent));
      _showNewComment();
    });
  }

  // ----------------------------------------------------------------
  // ACTIONS
  // ----------------------------------------------------------------

  Future<void> _attach() async {
    FocusManager.instance.primaryFocus?.unfocus();
    try {
      final m = await pickAttachment(
        context: context,
        palette: widget.palette,
        bookclubId: widget.bookclubId,
      );
      if (m == null || !mounted) return;

      if (m.type == 'sticker') {
        await _send(override: m); // stickers send straight away
      } else {
        setState(() {
          _pending = m;
          _error = null;
        });
      }
    } catch (e) {
      debugPrint('ATTACH ERROR: $e');
      if (mounted) setState(() => _error = attachErrorMessage(e));
    }
  }

  Future<void> _send({PendingMedia? override}) async {
    final media = override ?? _pending;
    final text = override != null ? '' : _input.text.trim();
    if ((text.isEmpty && media == null) || _sending) return;

    setState(() {
      _sending = true;
      _error = null;
    });

    try {
      // the thread is only created with the first comment
      if (_thread == null) {
        final d = widget.draft!;
        _thread = await CommentService.createThread(
          bookId: widget.bookId,
          bookclubId: widget.bookclubId,
          start: d.start,
          end: d.end,
          quote: d.quote,
        );
        _watch();
      }

      // gallery pictures are uploaded now; the other kinds already have a link
      String? mediaUrl = media?.url;
      if (media?.file != null) {
        mediaUrl = await CommentService.uploadMedia(
          bookclubId: widget.bookclubId,
          file: media!.file!,
          ext: media.ext,
        );
      }

      await CommentService.addComment(
        threadId: _thread!.id,
        bookId: widget.bookId,
        body: text,
        mediaUrl: mediaUrl,
        mediaType: media?.type,
        parentId: _replyingTo == null
            ? null
            : (_replyingTo!.parentId ?? _replyingTo!.id),
      );

      if (override == null) _input.clear();
      if (mounted) {
        setState(() {
          _pending = override == null ? null : _pending;
          _replyingTo = override == null ? null : _replyingTo;
        });
      }
      await _load();

      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (_scroll.hasClients) {
          _scroll.animateTo(
            _scroll.position.maxScrollExtent,
            duration: const Duration(milliseconds: 250),
            curve: Curves.easeOut,
          );
        }
      });
    } catch (e) {
      debugPrint('COMMENT SEND ERROR: $e');
      if (mounted) {
        final msg = e.toString();
        setState(() => _error = msg.contains('too big')
            ? 'That file is too big (max 8 MB).'
            : SafetyService.isBlockedWords(e)
                ? SafetyService.blockedWordsMessage
                : 'Could not send. Check your connection.');
      }
    } finally {
      if (mounted) setState(() => _sending = false);
    }
  }

  Future<void> _toggleLike(ReaderComment c) async {
    final wasLiked = c.likedByMe;
    setState(() {
      c.likedByMe = !wasLiked;
      c.likes += wasLiked ? -1 : 1;
    });
    try {
      await CommentService.setLike(c.id, !wasLiked);
    } catch (e) {
      debugPrint('LIKE ERROR: $e');
      if (!mounted) return;
      setState(() {
        c.likedByMe = wasLiked;
        c.likes += wasLiked ? 1 : -1;
      });
    }
  }

  Future<void> _delete(ReaderComment c) async {
    final p = widget.palette;
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: p.bar,
        title: Text('Delete comment?',
            style: GoogleFonts.figtree(color: p.text)),
        content: Text(
          c.parentId == null
              ? 'Replies to it will be deleted too.'
              : 'This can\'t be undone.',
          style: GoogleFonts.figtree(color: p.text.withOpacity(0.8)),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: Text('Cancel', style: GoogleFonts.figtree(color: p.text)),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: Text('Delete',
                style: GoogleFonts.figtree(color: p.accent(context))),
          ),
        ],
      ),
    );
    if (ok != true) return;

    try {
      await CommentService.deleteComment(c.id, mediaUrl: c.mediaUrl);
      await _load();
      if (_comments.isEmpty && mounted) Navigator.pop(context);
    } catch (e) {
      debugPrint('DELETE ERROR: $e');
      if (mounted) setState(() => _error = 'Could not delete.');
    }
  }

  Future<void> _reportOrBlock(ReaderComment c) async {
    final blocked = await showSafetyMenu(
      context,
      kind: ReportKind.comment,
      id: c.id,
      userId: c.userId,
      username: c.name,
    );
    if (blocked && mounted) await _load();
  }

  void _reply(ReaderComment c) {
    setState(() => _replyingTo = c);
    if (c.parentId != null) {
      // replying to a reply: start with their name
      _input.text = '@${c.name} ';
      _input.selection = TextSelection.collapsed(offset: _input.text.length);
    }
    _focus.requestFocus();
  }

  void _viewImage(String url) {
    showDialog(
      context: context,
      builder: (ctx) => Dialog.fullscreen(
        backgroundColor: Colors.black,
        child: Stack(
          children: [
            Positioned.fill(
              child: InteractiveViewer(
                minScale: 1,
                maxScale: 5,
                child: Center(
                  child: Image(
                    image: url.startsWith('http')
                        ? netImage(url, width: null)
                        : FileImage(File(url)),
                    fit: BoxFit.contain,
                    errorBuilder: (_, __, ___) => const Icon(
                      Icons.broken_image_outlined,
                      color: Colors.white54,
                      size: 48,
                    ),
                  ),
                ),
              ),
            ),
            SafeArea(
              child: Align(
                alignment: Alignment.topRight,
                child: IconButton(
                  icon: const Icon(Icons.close, color: Colors.white),
                  onPressed: () => Navigator.pop(ctx),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ----------------------------------------------------------------
  // UI
  // ----------------------------------------------------------------

  @override
  Widget build(BuildContext context) {
    final p = widget.palette;
    final media = MediaQuery.of(context);
    final double avail =
        media.size.height - media.viewInsets.bottom - media.padding.top - 12;
    final double height = math.min(media.size.height * 0.82, avail);

    return Padding(
      padding: EdgeInsets.only(bottom: media.viewInsets.bottom),
      child: Container(
        height: height,
        decoration: BoxDecoration(
          color: p.bar,
          borderRadius: const BorderRadius.vertical(top: Radius.circular(22)),
        ),
        child: Column(
          children: [
            const SizedBox(height: 8),
            Container(
              width: 40,
              height: 4,
              decoration: BoxDecoration(
                color: p.track,
                borderRadius: BorderRadius.circular(2),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 12, 8, 4),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Comments',
                          style: GoogleFonts.breeSerif(
                            fontSize: 22,
                            color: p.text,
                          ),
                        ),
                        if (widget.subtitle != null)
                          Padding(
                            padding: const EdgeInsets.only(top: 3),
                            child: Text(
                              widget.subtitle!,
                              style: GoogleFonts.figtree(
                                fontSize: 13,
                                color: p.muted,
                              ),
                            ),
                          ),
                      ],
                    ),
                  ),
                  IconButton(
                    icon: Icon(Icons.close, color: p.muted),
                    onPressed: () => Navigator.pop(context),
                  ),
                ],
              ),
            ),

            // the passage this conversation is about
            Container(
              width: double.infinity,
              margin: const EdgeInsets.fromLTRB(20, 4, 20, 10),
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: p.accent(context).withOpacity(0.14),
                borderRadius: BorderRadius.circular(10),
                border: Border(
                  left: BorderSide(color: p.accent(context), width: 3),
                ),
              ),
              child: Text(
                _quote,
                maxLines: 4,
                overflow: TextOverflow.ellipsis,
                style: GoogleFonts.breeSerif(
                  fontSize: 14,
                  height: 1.4,
                  color: p.text,
                ),
              ),
            ),
            Divider(height: 1, color: p.track),

            Expanded(child: _buildList(p)),

            if (_error != null)
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 6, 20, 0),
                child: Align(
                  alignment: Alignment.centerLeft,
                  child: Text(
                    _error!,
                    style: GoogleFonts.figtree(
                      fontSize: 12,
                      color: p.accent(context),
                    ),
                  ),
                ),
              ),

              widget.readOnly
                ? Container(
                    width: double.infinity,
                    padding: EdgeInsets.fromLTRB(
                        20, 14, 20, 14 + media.padding.bottom),
                    decoration: BoxDecoration(
                      border: Border(top: BorderSide(color: p.track)),
                    ),
                    child: Text(
                      'Saved copy. Comments are read-only.',
                      textAlign: TextAlign.center,
                      style: GoogleFonts.figtree(fontSize: 13, color: p.muted),
                    ),
                  )
              : _buildInput(p, media.padding.bottom),
          ],
        ),
      ),
    );
  }

  Widget _buildList(ReaderPalette p) {
    if (_loading) {
      return Center(
        child: CircularProgressIndicator(color: p.accent(context)),
      );
    }

    if (_comments.isEmpty) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(32),
          child: Text(
            _thread == null
                ? 'Be the first to comment on this passage.'
                : 'No comments yet.',
            textAlign: TextAlign.center,
            style: GoogleFonts.figtree(fontSize: 14, color: p.muted),
          ),
        ),
      );
    }

    // top-level comments, each followed by its replies. A reply whose comment
    // is hidden (its writer is blocked) stands on its own.
    final rows = <({ReaderComment c, bool reply})>[];
    final ids = {for (final c in _comments) c.id};
    for (final top in _comments.where((c) => !ids.contains(c.parentId))) {
      rows.add((c: top, reply: false));
      for (final r in _comments.where((c) => c.parentId == top.id)) {
        rows.add((c: r, reply: true));
      }
    }

    return ListView.separated(
      controller: _scroll,
      padding: const EdgeInsets.symmetric(vertical: 6),
      itemCount: rows.length,
      separatorBuilder: (_, __) => Divider(
        height: 1,
        indent: 20,
        endIndent: 20,
        color: p.track.withOpacity(0.6),
      ),
      itemBuilder: (_, i) {
        final tile = _tile(p, rows[i].c, rows[i].reply);
        if (rows[i].c.id != widget.newComment) return tile;
        return ColoredBox(
          key: _newRow,
          color: p.accent(context).withOpacity(0.08),
          child: tile,
        );
      },
    );
  }

  Widget _mediaView(ReaderPalette p, ReaderComment c) {
    if (!c.mediaUrl!.startsWith('http')) {
      final sticker = c.mediaType == 'sticker';
      return Padding(
        padding: const EdgeInsets.only(top: 6),
        child: GestureDetector(
          onTap: sticker ? null : () => _viewImage(c.mediaUrl!),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(sticker ? 0 : 12),
            child: Image.file(
              File(c.mediaUrl!),
              width: sticker ? 120 : 220,
              fit: sticker ? BoxFit.contain : BoxFit.cover,
              errorBuilder: (_, __, ___) => Container(
                width: 120,
                height: 80,
                color: p.track,
                child: Icon(Icons.broken_image_outlined, color: p.muted),
              ),
            ),
          ),
        ),
      );
    }
    final bool sticker = c.mediaType == 'sticker';
    final double w = sticker ? 120 : 220;

    return Padding(
      padding: const EdgeInsets.only(top: 6),
      child: GestureDetector(
        onTap: sticker ? null : () => _viewImage(c.mediaUrl!),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(sticker ? 0 : 12),
          child: ConstrainedBox(
            constraints: BoxConstraints(maxWidth: w, maxHeight: 260),
            child: Image(
              image: netImage(c.mediaUrl!, width: kCoverWidth),
              width: w,
              fit: sticker ? BoxFit.contain : BoxFit.cover,
              loadingBuilder: (context, child, progress) => progress == null
                  ? child
                  : Container(
                      width: w,
                      height: 120,
                      color: p.track.withOpacity(0.5),
                      child: Center(
                        child: SizedBox(
                          width: 20,
                          height: 20,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: p.accent(context),
                          ),
                        ),
                      ),
                    ),
              errorBuilder: (_, __, ___) => Container(
                width: w,
                height: 80,
                color: p.track,
                child: Icon(Icons.broken_image_outlined, color: p.muted),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _tile(ReaderPalette p, ReaderComment c, bool isReply) {
    final ImageProvider image = avatarProvider(c.avatar);
    // final String? av = c.avatar;
    // final ImageProvider image = (av != null && av.startsWith('http'))
    // ? NetworkImage(av)
    // : (av != null && File(av).existsSync())
    //     ? FileImage(File(av))
    //     : const AssetImage('assets/pfp.png');
    // final ImageProvider image = (av != null && av.startsWith('http'))
    //     ? NetworkImage(av)
    //     : const AssetImage('assets/pfp.png');
    final bool mine = c.userId == CommentService.myId;

    return Padding(
      padding: EdgeInsets.fromLTRB(isReply ? 56 : 20, 12, 12, 10),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          CircleAvatar(
            radius: isReply ? 14 : 18,
            backgroundColor: p.track,
            backgroundImage: image,
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Flexible(
                      child: Text(
                        c.name,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: GoogleFonts.breeSerif(
                          fontSize: 14,
                          color: p.text,
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Text(
                      _ago(c.createdAt),
                      style:
                          GoogleFonts.figtree(fontSize: 12, color: p.muted),
                    ),
                  ],
                ),
                if (c.body.trim().isNotEmpty) ...[
                  const SizedBox(height: 3),
                  Text(
                    c.body,
                    style: GoogleFonts.figtree(
                      fontSize: 14,
                      height: 1.35,
                      color: p.text,
                    ),
                  ),
                ],
                if (c.hasMedia) _mediaView(p, c),
                const SizedBox(height: 6),
                Row(
                  children: [
                    if (!widget.readOnly)
                      InkWell(
                        onTap: () => _reply(c),
                        child: Padding(
                          padding: const EdgeInsets.symmetric(vertical: 4),
                          child: Row(
                            children: [
                              Icon(Icons.reply, size: 16, color: p.muted),
                              const SizedBox(width: 4),
                              Text(
                                'Reply',
                                style: GoogleFonts.figtree(
                                  fontSize: 13,
                                  color: p.muted,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    const Spacer(),
                    if (mine && !widget.readOnly)
                      IconButton(
                        visualDensity: VisualDensity.compact,
                        icon: Icon(Icons.delete_outline,
                            size: 18, color: p.muted),
                        onPressed: () => _delete(c),
                      ),
                    if (!mine && !widget.readOnly && c.userId.isNotEmpty)
                      IconButton(
                        visualDensity: VisualDensity.compact,
                        tooltip: 'Report or block',
                        icon: Icon(Icons.more_horiz, size: 20, color: p.muted),
                        onPressed: () => _reportOrBlock(c),
                      ),
                    InkWell(
                      onTap: widget.readOnly ? null : () => _toggleLike(c),
                      // onTap: () => widget.readOnly ? null : () => _toggleLike(c),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 6, vertical: 4),
                        child: Row(
                          children: [
                            Icon(
                              c.likedByMe
                                  ? Icons.favorite
                                  : Icons.favorite_border,
                              size: 17,
                              color:
                                  c.likedByMe ? p.accent(context) : p.muted,
                            ),
                            const SizedBox(width: 4),
                            Text(
                              '${c.likes}',
                              style: GoogleFonts.figtree(
                                fontSize: 13,
                                color: c.likedByMe
                                    ? p.accent(context)
                                    : p.muted,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _pendingPreview(ReaderPalette p) {
    final m = _pending!;
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Align(
        alignment: Alignment.centerLeft,
        child: Stack(
          children: [
            ClipRRect(
              borderRadius: BorderRadius.circular(10),
              child: SizedBox(
                width: 90,
                height: 90,
                child: m.file != null
                    ? Image.file(m.file!, fit: BoxFit.cover)
                    : Image.network(
                        m.url!,
                        fit: BoxFit.cover,
                        errorBuilder: (_, __, ___) => Container(
                          color: p.track,
                          child: Icon(Icons.broken_image_outlined,
                              color: p.muted),
                        ),
                      ),
              ),
            ),
            Positioned(
              top: 3,
              right: 3,
              child: GestureDetector(
                onTap: () => setState(() => _pending = null),
                child: const CircleAvatar(
                  radius: 10,
                  backgroundColor: Colors.black54,
                  child: Icon(Icons.close, size: 13, color: Colors.white),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildInput(ReaderPalette p, double bottomSafe) {
    return Container(
      decoration: BoxDecoration(
        color: p.bar,
        border: Border(top: BorderSide(color: p.track)),
      ),
      padding: EdgeInsets.fromLTRB(14, 8, 14, 10 + bottomSafe),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (_replyingTo != null)
            Padding(
              padding: const EdgeInsets.only(bottom: 6),
              child: Row(
                children: [
                  Icon(Icons.reply, size: 16, color: p.muted),
                  const SizedBox(width: 6),
                  Expanded(
                    child: Text(
                      'Replying to ${_replyingTo!.name}',
                      style: GoogleFonts.figtree(fontSize: 12, color: p.muted),
                    ),
                  ),
                  InkWell(
                    onTap: () {
                      setState(() => _replyingTo = null);
                      _input.clear();
                    },
                    child: Icon(Icons.close, size: 16, color: p.muted),
                  ),
                ],
              ),
            ),
          if (_pending != null) _pendingPreview(p),
          Container(
            decoration: BoxDecoration(
              border: Border.all(color: p.track),
              borderRadius: BorderRadius.circular(14),
            ),
            padding: const EdgeInsets.fromLTRB(4, 2, 6, 2),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Padding(
                  padding: const EdgeInsets.only(bottom: 2),
                  child: IconButton(
                    icon: Icon(Icons.add_photo_alternate_outlined,
                        color: p.muted),
                    onPressed: _sending ? null : _attach,
                  ),
                ),
                Expanded(
                  child: TextField(
                    controller: _input,
                    focusNode: _focus,
                    minLines: 1,
                    maxLines: 4,
                    maxLength: 500,
                    buildCounter: (context,
                        {required currentLength, required isFocused, maxLength}) {
                      if (currentLength < 450) return null;
                      final atLimit = currentLength >= (maxLength ?? 500);
                      return Text(
                        atLimit
                            ? 'Limit reached ($currentLength / $maxLength)'
                            : '$currentLength / $maxLength',
                        style: GoogleFonts.figtree(
                          fontSize: 11,
                          color: atLimit ? p.accent(context) : p.muted,
                        ),
                      );
                    },
                    textCapitalization: TextCapitalization.sentences,
                    cursorColor: p.accent(context),
                    style: GoogleFonts.figtree(fontSize: 14, color: p.text),
                    decoration: InputDecoration(
                      hintText: 'Add Comment',
                      hintStyle:
                          GoogleFonts.figtree(fontSize: 14, color: p.muted),
                      border: InputBorder.none,
                      counterText: '',
                      contentPadding:
                          const EdgeInsets.symmetric(vertical: 12),
                    ),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.only(bottom: 6),
                  child: GestureDetector(
                    onTap: () => _send(),
                    child: Container(
                      width: 34,
                      height: 34,
                      decoration: BoxDecoration(
                        color: p.accent(context),
                        borderRadius: BorderRadius.circular(9),
                      ),
                      child: _sending
                          ? const Padding(
                              padding: EdgeInsets.all(9),
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                color: Colors.white,
                              ),
                            )
                          : const Icon(Icons.send_rounded,
                              color: Colors.white, size: 18),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  String _ago(DateTime d) {
    final diff = DateTime.now().difference(d);
    if (diff.inMinutes < 1) return 'just now';
    if (diff.inMinutes < 60) return '${diff.inMinutes}m ago';
    if (diff.inHours < 24) return '${diff.inHours}h ago';
    if (diff.inDays < 30) return '${diff.inDays}d ago';
    if (diff.inDays < 365) return '${diff.inDays ~/ 30} months ago';
    return '${diff.inDays ~/ 365}y ago';
  }
}