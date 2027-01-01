import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import 'package:deer_bookclub_app/services/safety_service.dart';
import 'package:deer_bookclub_app/widgets/avatars/user_avatar.dart';
import 'package:deer_bookclub_app/widgets/popups/report_sheet.dart';

import '../comments/comment_input.dart';
import '../comments/comment_media.dart';
import '../comments/comment_models.dart';
import '../comments/comment_parts.dart';
import '../comments/comment_service.dart';
import '../models/reader_settings.dart';
import '../places/places_strip.dart';
import '../widgets/drop_notice.dart';
import 'chapter_joins.dart';
import 'chat_models.dart';

/// The club's comments on this book as one chat, in the order of the book and
/// only up to my place. It is almost as tall as the screen.
Future<void> showChatSheet({
  required BuildContext context,
  required ReaderPalette palette,
  required String bookId,
  required String bookclubId,
  required ValueListenable<ChatView> view,
  required int Function(CommentThread) pageOf,
  required ChatSpot Function() here,
  required Future<void> Function() refresh, // brings a newer [view]
  required Future<void> Function(CommentThread) onOpenThread,
  String Function(CommentThread)? chapterOf, // "Chapter 13", after its end
  Future<void> Function(CommentThread)? onOpenChapter,
  ChapterChat? chapter,
  Map<String, List<ReaderComment>>? offline, // of a saved copy: read-only
}) {
  // the sheet itself isn't told about the clock and the camera at the top
  final top = math.max(24.0, MediaQuery.paddingOf(context).top + 8);
  return showModalBottomSheet(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    builder: (_) => _ChatSheet(
      palette: palette,
      bookId: bookId,
      bookclubId: bookclubId,
      view: view,
      pageOf: pageOf,
      here: here,
      refresh: refresh,
      onOpenThread: onOpenThread,
      chapterOf: chapterOf,
      onOpenChapter: onOpenChapter,
      chapter: chapter,
      offline: offline,
      top: top,
    ),
  );
}

class _ChatSheet extends StatefulWidget {
  final ReaderPalette palette;
  final String bookId;
  final String bookclubId;
  final ValueListenable<ChatView> view;
  final int Function(CommentThread) pageOf;
  final ChatSpot Function() here;
  final Future<void> Function() refresh;
  final Future<void> Function(CommentThread) onOpenThread;
  final String Function(CommentThread)? chapterOf;
  final Future<void> Function(CommentThread)? onOpenChapter;
  final ChapterChat? chapter;
  final Map<String, List<ReaderComment>>? offline;
  final double top;

  const _ChatSheet({
    required this.palette,
    required this.bookId,
    required this.bookclubId,
    required this.view,
    required this.pageOf,
    required this.here,
    required this.refresh,
    required this.onOpenThread,
    required this.chapterOf,
    required this.onOpenChapter,
    required this.chapter,
    required this.offline,
    required this.top,
  });

  @override
  State<_ChatSheet> createState() => _ChatSheetState();
}

class _ChatSheetState extends State<_ChatSheet> {
  static const _step = 60; // messages to load at a time

  final _input = TextEditingController();
  final _focus = FocusNode();
  final _scroll = ScrollController();
  final _mine = GlobalKey(); // the message I just sent

  Map<String, List<ReaderComment>> _messages = {}; // by thread
  List<CommentThread> _shown = []; // the threads in [_messages], in order
  int _limit = _step;
  bool _loading = true;
  Future<void>? _running;
  bool _again = false; // asked for while loading
  bool _failed = false;

  ({CommentThread thread, ReaderComment to})? _answering;
  String? _sentIn; // the thread I just wrote in

  // in a chapter's chat
  bool _earlier = false; // also show what was said during the chapter
  bool _down = false; // far enough up for the button back to the latest
  ChapterJoin? _arrived;

  bool get _readOnly => widget.offline != null;

  @override
  void initState() {
    super.initState();
    widget.view.addListener(_load);
    _scroll.addListener(_onScroll);
    widget.chapter?.joins.addListener(_redraw);
    widget.chapter?.arrived.addListener(_onArrival);
    _load();
  }

  @override
  void dispose() {
    widget.view.removeListener(_load);
    widget.chapter?.joins.removeListener(_redraw);
    widget.chapter?.arrived.removeListener(_onArrival);
    _input.dispose();
    _focus.dispose();
    _scroll.dispose();
    super.dispose();
  }

  // ---- a chapter's chat ----

  void _redraw() => setState(() {});

  void _onArrival() {
    final who = widget.chapter!.arrived.value;
    if (who != null && widget.chapter!.isHere(who)) {
      setState(() => _arrived = who);
    }
  }

  List<ChapterJoin> get _joins => [
    for (final j in widget.chapter?.joins.value ?? const <ChapterJoin>[])
      if (widget.chapter!.isHere(j)) j,
  ];

  /// Something was said during the chapter, and it isn't shown yet.
  bool get _hidesEarlier =>
      widget.chapter != null &&
      !_earlier &&
      widget.view.value.threads.any((t) => !t.afterChapter && t.count > 0);

  void _showEarlier() {
    if (!_hidesEarlier) return;
    setState(() => _earlier = true);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || !_scroll.hasClients) return;
      final at = _scroll.position;
      _scroll.animateTo(
        math.min(at.pixels + at.viewportDimension * 0.7, at.maxScrollExtent),
        duration: const Duration(milliseconds: 350),
        curve: Curves.easeOutCubic,
      );
    });
  }

  // ---- loading ----

  /// The newest pages first: enough threads, from the end, for [_limit].
  List<CommentThread> get _wanted {
    final all = widget.view.value.threads;
    var from = all.length;
    for (var n = 0; from > 0 && n < _limit; from--) {
      n += all[from - 1].count;
    }
    return all.sublist(from);
  }

  bool get _hasMore => _shown.length < widget.view.value.threads.length;

  void _onScroll() {
    final at = _scroll.position;
    final down = widget.chapter != null && at.pixels > 240;
    if (down != _down) setState(() => _down = down);
    if (_running != null || !_hasMore || at.pixels < at.maxScrollExtent - 400)
      return;
    _limit += _step;
    _load();
  }

  /// Done once everything asked for so far is on screen.
  Future<void> _load() {
    _again = true;
    return _running ??= _loadAll().whenComplete(() => _running = null);
  }

  Future<void> _loadAll() async {
    while (_again && mounted) {
      _again = false;
      await _loadWanted();
    }
  }

  Future<void> _loadWanted() async {
    final wanted = _wanted;
    try {
      final next = <String, List<ReaderComment>>{};
      final ask = <String>[];
      final offline = widget.offline;
      for (final t in wanted) {
        if (offline != null) {
          final blocked = SafetyService.blockedIds.value;
          next[t.id] = [
            for (final c in offline[t.id] ?? const <ReaderComment>[])
              if (!blocked.contains(c.userId)) c,
          ];
          continue;
        }
        final have = _messages[t.id];
        have != null && have.length == t.count
            ? next[t.id] = have
            : ask.add(t.id);
      }
      for (var i = 0; i < ask.length; i += 40) {
        next.addAll(
          await CommentService.loadCommentsOf(
            ask.sublist(i, math.min(i + 40, ask.length)),
          ),
        );
      }
      if (!mounted) return;
      setState(() {
        _messages = next;
        _shown = wanted;
        _loading = false;
        _failed = false;
      });
    } catch (e) {
      debugPrint('CHAT LOAD ERROR: $e');
      if (!mounted) return;
      setState(() {
        _loading = false;
        _failed = true;
      });
    }
  }

  // ---- writing ----

  Future<void> _send(String text, String? mediaUrl, String? mediaType) async {
    final answer = _answering;
    var thread = answer?.thread;
    if (thread == null) {
      final at = widget.here();
      thread =
          at.thread ??
          await CommentService.createThread(
            bookId: widget.bookId,
            bookclubId: widget.bookclubId,
            start: at.start,
            end: at.end,
            quote: '', // a chat message: see CommentThread.chatOnly
          );
    }
    await CommentService.addComment(
      threadId: thread.id,
      bookId: widget.bookId,
      body: text,
      mediaUrl: mediaUrl,
      mediaType: mediaType,
      parentId: answer == null ? null : answer.to.parentId ?? answer.to.id,
    );
    _sentIn = thread.id;
    if (mounted && mediaType != 'sticker') setState(() => _answering = null);
  }

  Future<void> _sent() async {
    await widget.refresh();
    await _load();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || !_scroll.hasClients) return;
      final row = _mine.currentContext;
      if (row != null) {
        Scrollable.ensureVisible(
          row,
          alignment: 0.5,
          duration: const Duration(milliseconds: 250),
          curve: Curves.easeOut,
        );
      } else if (_shown.isNotEmpty && _shown.last.id == _sentIn) {
        _scroll.animateTo(
          0,
          duration: const Duration(milliseconds: 250),
          curve: Curves.easeOut,
        );
      }
    });
  }

  String? get _note {
    final answer = _answering;
    if (answer != null) {
      final name = answer.to.name;
      final page = widget.pageOf(answer.thread);
      if (page == widget.here().page) return 'Replying to $name';
      return answer.to.userId == CommentService.myId
          ? 'Writing under page ${page + 1}'
          : 'Writing under page ${page + 1}, so $name can see it';
    }
    final at = widget.here();
    return at.ahead
        ? 'Writing under page ${at.page + 1}. '
              'Friends see it when they get there'
        : null;
  }

  // ---- one message ----

  Future<void> _menu(CommentThread t, ReaderComment c) async {
    final p = widget.palette;
    final mine = c.userId == CommentService.myId;
    _focus.unfocus();
    final choice = await showModalBottomSheet<String>(
      context: context,
      backgroundColor: p.bar,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(18)),
      ),
      builder: (context) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 8),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              for (final (icon, label) in [
                (Icons.reply, 'Reply'),
                if (mine) (Icons.delete_outline, 'Delete'),
                if (!mine && c.userId.isNotEmpty)
                  (Icons.more_horiz, 'Report or block'),
              ])
                ListTile(
                  leading: Icon(icon, color: p.text),
                  title: Text(
                    label,
                    style: GoogleFonts.figtree(fontSize: 15, color: p.text),
                  ),
                  onTap: () => Navigator.pop(context, label),
                ),
            ],
          ),
        ),
      ),
    );
    if (!mounted) return;
    switch (choice) {
      case 'Reply':
        setState(() => _answering = (thread: t, to: c));
        _focus.requestFocus();
      case 'Delete':
        await _delete(t, c);
      case 'Report or block':
        final blocked = await showSafetyMenu(
          context,
          kind: ReportKind.comment,
          id: c.id,
          userId: c.userId,
          username: c.name,
        );
        if (blocked && mounted) {
          // only counts tell what changed, and theirs may be in any thread
          _messages = {};
          await widget.refresh();
        }
    }
  }

  Future<void> _delete(CommentThread t, ReaderComment c) async {
    final answers =
        _messages[t.id]?.any((other) => other.parentId == c.id) ?? false;
    final ok = await confirmDelete(
      context,
      widget.palette,
      title: 'Delete message?',
      message: answers
          ? 'Replies to it will be deleted too.'
          : 'This can\'t be undone.',
    );
    if (!ok) return;
    try {
      await CommentService.deleteComment(c.id, mediaUrl: c.mediaUrl);
      if (!mounted) return;
      if (_answering?.to.id == c.id) setState(() => _answering = null);
      _messages.remove(t.id);
      await widget.refresh();
    } catch (e) {
      debugPrint('CHAT DELETE ERROR: $e');
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Could not delete. Try again.')),
      );
    }
  }

  // ---- UI ----

  @override
  Widget build(BuildContext context) {
    final p = widget.palette;
    final media = MediaQuery.of(context);
    final chapter = widget.chapter;
    return Padding(
      padding: EdgeInsets.only(bottom: media.viewInsets.bottom),
      child: Container(
        height: math.max(
          0,
          media.size.height - media.viewInsets.bottom - widget.top,
        ),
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
              padding: const EdgeInsets.fromLTRB(20, 8, 8, 4),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          chapter == null ? 'Chat' : '${chapter.heading} chat',
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: GoogleFonts.breeSerif(
                            fontSize: 22,
                            height: 1.2,
                            color: p.text,
                          ),
                        ),
                        if (chapter != null)
                          Padding(
                            padding: const EdgeInsets.only(top: 2, bottom: 4),
                            child: Text(
                              'Everyone here has finished it',
                              style: GoogleFonts.figtree(
                                fontSize: 13,
                                color: p.muted,
                              ),
                            ),
                          ),
                      ],
                    ),
                  ),
                  if (chapter != null) _faces(p),
                  IconButton(
                    tooltip: 'Close',
                    icon: Icon(Icons.close, color: p.muted),
                    onPressed: () => Navigator.pop(context),
                  ),
                ],
              ),
            ),
            Divider(height: 1, color: p.track),
            Expanded(child: chapter == null ? _list(p) : _chapterList(p)),
            if (_readOnly)
              Container(
                width: double.infinity,
                padding: EdgeInsets.fromLTRB(
                  20,
                  14,
                  20,
                  14 + media.padding.bottom,
                ),
                decoration: BoxDecoration(
                  border: Border(top: BorderSide(color: p.track)),
                ),
                child: Text(
                  'Saved copy. The chat is read-only.',
                  textAlign: TextAlign.center,
                  style: GoogleFonts.figtree(fontSize: 13, color: p.muted),
                ),
              )
            else
              CommentInput(
                palette: p,
                bookclubId: widget.bookclubId,
                controller: _input,
                focus: _focus,
                hint: chapter == null
                    ? 'Say something'
                    : 'Talk about ${chapter.name}',
                note: _note,
                onCloseNote: _answering == null
                    ? null
                    : () => setState(() => _answering = null),
                bottomSafe: media.padding.bottom,
                onSend: _send,
                onSent: _sent,
              ),
          ],
        ),
      ),
    );
  }

  Widget _faces(ReaderPalette p) {
    final here = _joins;
    return ExcludeSemantics(
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          for (final j in here.skip(math.max(0, here.length - 4)))
            Align(
              widthFactor: 0.75,
              child: PlaceFace(avatar: j.avatar, size: 30, edge: p.bar),
            ),
        ],
      ),
    );
  }

  /// The list, and what floats over it.
  Widget _chapterList(ReaderPalette p) {
    final accent = p.accent(context);
    final arrived = _arrived;
    final back = Color.alphaBlend(p.text.withOpacity(0.12), p.bar);
    return Stack(
      children: [
        Positioned.fill(
          child: NotificationListener<OverscrollNotification>(
            onNotification: (n) {
              if (n.overscroll > 0) _showEarlier(); // pulled past the top
              return false;
            },
            child: _list(p),
          ),
        ),
        if (!_loading && _hidesEarlier)
          Positioned(
            top: 8,
            left: 20,
            right: 20,
            child: Center(
              child: Material(
                color: back,
                elevation: 4,
                shape: StadiumBorder(side: BorderSide(color: p.track)),
                child: InkWell(
                  customBorder: const StadiumBorder(),
                  onTap: _showEarlier,
                  child: Container(
                    constraints: const BoxConstraints(minHeight: 44),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 18,
                      vertical: 8,
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(Icons.arrow_upward, size: 17, color: accent),
                        const SizedBox(width: 8),
                        Flexible(
                          child: Text(
                            'Everything said in this chapter',
                            style: GoogleFonts.figtree(
                              fontSize: 14,
                              fontWeight: FontWeight.w600,
                              color: p.text,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        if (_down)
          Positioned(
            right: 20,
            bottom: 14,
            child: Material(
              color: back,
              elevation: 4,
              shape: CircleBorder(side: BorderSide(color: p.track)),
              child: IconButton(
                tooltip: 'Back to the latest',
                icon: Icon(Icons.arrow_downward, size: 20, color: accent),
                onPressed: () => _scroll.animateTo(
                  0,
                  duration: const Duration(milliseconds: 350),
                  curve: Curves.easeOutCubic,
                ),
              ),
            ),
          ),
        if (arrived != null)
          Positioned(
            top: 0,
            left: 12,
            right: 12,
            child: DropNotice(
              key: ValueKey('${arrived.userId} ${arrived.at}'),
              avatar: arrived.avatar,
              title: '${arrived.name} finished ${widget.chapter!.name}',
              text: '${arrived.name} is in the chat now',
              palette: p,
              onGone: () => setState(() => _arrived = null),
            ),
          ),
      ],
    );
  }

  Widget _finishedLine(ReaderPalette p, String heading) {
    final accent = p.accent(context);
    final line = Expanded(child: Divider(height: 1, color: accent));
    return Padding(
      padding: const EdgeInsets.only(top: 2, bottom: 12),
      child: Row(
        children: [
          line,
          ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 240),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 12),
              child: Text(
                '$heading finished',
                textAlign: TextAlign.center,
                style: GoogleFonts.figtree(
                  fontSize: 14,
                  fontWeight: FontWeight.w700,
                  color: accent,
                ),
              ),
            ),
          ),
          line,
        ],
      ),
    );
  }

  Widget _joinLine(ReaderPalette p, ChapterJoin j) => Padding(
    padding: const EdgeInsets.only(bottom: 12),
    child: Text(
      j.mine ? 'You joined' : '${j.name} finished the chapter and joined',
      textAlign: TextAlign.center,
      style: GoogleFonts.figtree(fontSize: 13, color: p.muted),
    ),
  );

  /// From the bottom up: what was said after the chapter, and who came when.
  List<Widget Function()> _talk(ReaderPalette p) {
    final rows = <({DateTime at, Widget Function() row})>[
      for (final j in _joins) (at: j.joinedAt, row: () => _joinLine(p, j)),
    ];
    for (final t in _shown.where((t) => t.afterChapter)) {
      final messages = _messages[t.id] ?? const <ReaderComment>[];
      for (final c in messages) {
        final last = t.id == _sentIn && identical(c, messages.last);
        rows.add((
          at: c.createdAt,
          row: () => _message(p, t, c, key: last ? _mine : null),
        ));
      }
    }
    rows.sort((a, b) => b.at.compareTo(a.at));
    return [
      for (final r in rows) r.row,
      () => _finishedLine(p, widget.chapter!.heading),
      if (_hidesEarlier) () => const SizedBox(height: 48), // under its button
    ];
  }

  Widget _list(ReaderPalette p) {
    if (_loading) {
      return Center(child: CircularProgressIndicator(color: p.accent(context)));
    }
    final ahead = widget.view.value.ahead;
    if (_failed && _shown.isEmpty) {
      return Center(
        child: TextButton(
          onPressed: () {
            setState(() => _loading = true);
            _load();
          },
          child: Text(
            'Could not load the chat. Tap to try again.',
            textAlign: TextAlign.center,
            style: GoogleFonts.figtree(color: p.accent(context)),
          ),
        ),
      );
    }

    // from the bottom up, as the list is drawn
    final rows = <Widget Function()>[if (ahead > 0) () => _spoilers(p, ahead)];
    final chapter = widget.chapter;
    if (chapter != null) rows.addAll(_talk(p));
    final hidden = _hidesEarlier;
    var any = chapter != null;
    for (var i = _shown.length - 1; i >= 0 && !hidden; i--) {
      final t = _shown[i];
      if (chapter != null && t.afterChapter) continue;
      final messages = _messages[t.id] ?? const <ReaderComment>[];
      if (messages.isEmpty) continue;
      any = true;
      for (final c in messages.reversed) {
        final last = t.id == _sentIn && identical(c, messages.last);
        rows.add(() => _message(p, t, c, key: last ? _mine : null));
      }
      if (t.afterChapter) {
        rows.add(
          () => Semantics(
            button: true,
            hint: 'Opens the chapter\'s chat',
            child: GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: () => widget.onOpenChapter?.call(t),
              child: _finishedLine(p, widget.chapterOf?.call(t) ?? 'Chapter'),
            ),
          ),
        );
        continue;
      }
      if (!t.chatOnly) {
        rows.add(
          () => Semantics(
            button: true,
            hint: 'Opens the comments',
            child: GestureDetector(
              onTap: () => widget.onOpenThread(t),
              child: CommentQuote(
                quote: t.quote,
                palette: p,
                margin: const EdgeInsets.only(bottom: 12),
              ),
            ),
          ),
        );
      }
      final page = widget.pageOf(t);
      final before = _shown
          .take(i)
          .where((o) => _messages[o.id]?.isNotEmpty ?? false)
          .lastOrNull;
      if (before == null || widget.pageOf(before) != page) {
        rows.add(
          () => Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: Text(
              'Page ${page + 1}',
              textAlign: TextAlign.center,
              style: GoogleFonts.figtree(
                fontSize: 12,
                fontWeight: FontWeight.w600,
                color: p.muted,
              ),
            ),
          ),
        );
      }
    }
    if (!any) return _empty(p, ahead);
    if (_hasMore && !hidden) {
      rows.add(
        () => Padding(
          padding: const EdgeInsets.only(bottom: 12),
          child: Center(
            child: SizedBox.square(
              dimension: 20,
              child: CircularProgressIndicator(
                strokeWidth: 2,
                color: p.accent(context),
              ),
            ),
          ),
        ),
      );
    }

    // a short chat starts at the top, a long one opens at the newest page
    return Align(
      alignment: Alignment.topCenter,
      child: ListView.builder(
        controller: _scroll,
        reverse: true,
        shrinkWrap: true,
        // pulling a short one down still asks for what was said before
        physics: chapter == null
            ? null
            : const AlwaysScrollableScrollPhysics(
                parent: ClampingScrollPhysics(),
              ),
        padding: const EdgeInsets.fromLTRB(20, 14, 20, 4),
        itemCount: rows.length,
        itemBuilder: (_, i) => rows[i](),
      ),
    );
  }

  Widget _empty(ReaderPalette p, int ahead) => LayoutBuilder(
    builder: (context, box) => SingleChildScrollView(
      child: ConstrainedBox(
        constraints: BoxConstraints(minHeight: box.maxHeight),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(Icons.chat_bubble_outline, size: 40, color: p.muted),
              const SizedBox(height: 14),
              Text(
                ahead > 0 ? 'Nothing here yet' : 'Nobody has written yet',
                textAlign: TextAlign.center,
                style: GoogleFonts.breeSerif(fontSize: 18, color: p.text),
              ),
              const SizedBox(height: 6),
              if (!_readOnly)
                ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 270),
                  child: Text(
                    'Say anything. Friends will find it when they get to '
                    'where you are.',
                    textAlign: TextAlign.center,
                    style: GoogleFonts.figtree(
                      fontSize: 14,
                      height: 1.4,
                      color: p.muted,
                    ),
                  ),
                ),
              if (ahead > 0) ...[
                const SizedBox(height: 28),
                _spoilers(p, ahead),
              ],
            ],
          ),
        ),
      ),
    ),
  );

  Widget _spoilers(ReaderPalette p, int ahead) {
    final red = ThemeData.estimateBrightnessForColor(p.bar) == Brightness.dark
        ? const Color(0xFFFF6B6B)
        : const Color(0xFFC62828);
    final line = Expanded(
      child: CustomPaint(size: const Size.fromHeight(2), painter: _Dashes(red)),
    );
    return Padding(
      padding: const EdgeInsets.only(top: 2, bottom: 12),
      child: Column(
        children: [
          Row(
            children: [
              line,
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 12),
                child: Text(
                  'spoilers',
                  style: GoogleFonts.figtree(
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
                    color: red,
                  ),
                ),
              ),
              line,
            ],
          ),
          const SizedBox(height: 5),
          Text(
            ahead == 1
                ? '1 message ahead. It shows when you get there.'
                : '$ahead messages ahead. They show when you get there.',
            textAlign: TextAlign.center,
            style: GoogleFonts.figtree(fontSize: 12, color: p.muted),
          ),
        ],
      ),
    );
  }

  Widget _message(
    ReaderPalette p,
    CommentThread t,
    ReaderComment c, {
    Key? key,
  }) {
    final mine = c.userId == CommentService.myId;
    final dark = ThemeData.estimateBrightnessForColor(p.bar) == Brightness.dark;
    final text = c.body.trim();
    final bubble = GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: _readOnly ? null : () => _menu(t, c),
      child: Column(
        crossAxisAlignment: mine
            ? CrossAxisAlignment.end
            : CrossAxisAlignment.start,
        children: [
          if (text.isNotEmpty)
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 9),
              decoration: BoxDecoration(
                color: mine
                    ? Color.alphaBlend(
                        p.accent(context).withOpacity(dark ? 0.26 : 0.16),
                        p.bar,
                      )
                    : Color.alphaBlend(p.text.withOpacity(0.09), p.bar),
                borderRadius: BorderRadius.circular(16),
              ),
              child: Text(
                text,
                style: GoogleFonts.figtree(
                  fontSize: 14,
                  height: 1.4,
                  color: p.text,
                ),
              ),
            ),
          if (c.hasMedia) CommentMedia(comment: c, palette: p),
        ],
      ),
    );

    if (mine) {
      return Padding(
        key: key,
        padding: const EdgeInsets.only(left: 70, bottom: 12),
        child: Align(alignment: Alignment.centerRight, child: bubble),
      );
    }
    return Padding(
      key: key,
      padding: const EdgeInsets.only(right: 46, bottom: 12),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          UserAvatar(avatarUrl: c.avatar, size: 30),
          const SizedBox(width: 10),
          Flexible(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Padding(
                  padding: const EdgeInsets.only(left: 4, bottom: 4),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.baseline,
                    textBaseline: TextBaseline.alphabetic,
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
                        commentAgo(c.createdAt),
                        style: GoogleFonts.figtree(
                          fontSize: 12,
                          color: p.muted,
                        ),
                      ),
                    ],
                  ),
                ),
                bubble,
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _Dashes extends CustomPainter {
  final Color color;
  const _Dashes(this.color);

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..strokeWidth = 2;
    final y = size.height / 2;
    for (var x = 0.0; x < size.width; x += 9) {
      canvas.drawLine(
        Offset(x, y),
        Offset(math.min(x + 5, size.width), y),
        paint,
      );
    }
  }

  @override
  bool shouldRepaint(_Dashes old) => old.color != color;
}
