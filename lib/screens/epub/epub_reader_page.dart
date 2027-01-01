import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:deer_bookclub_app/services/app_theme.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'package:deer_bookclub_app/models/book.dart';

import 'reader/bookmarks/bookmarks.dart';
import 'reader/highlights/highlight_sheet.dart';
import 'reader/highlights/highlights.dart';
import 'reader/models/reader_models.dart';
import 'reader/models/reader_settings.dart';
import 'reader/reader_config.dart';
import 'reader/services/epub_loader.dart';
import 'reader/services/paginator.dart';
import 'reader/widgets/animated_bar.dart';
import 'reader/widgets/looking_card.dart';
import 'reader/widgets/reader_bottom_bar.dart';
import 'reader/widgets/reader_drawer.dart';
import 'reader/widgets/reader_footer.dart';
import 'reader/widgets/reader_page_content.dart';
import 'reader/widgets/reader_settings_popup.dart';
import 'reader/widgets/reader_top_bar.dart';
import 'reader/highlights/note_sheet.dart';
import 'reader/search/search_page.dart';
import 'reader/search/search_service.dart';
import 'reader/chat/book_sections.dart';
import 'reader/chat/chapter_end.dart';
import 'reader/chat/chapter_joins.dart';
import 'reader/chat/chat_button.dart';
import 'reader/chat/chat_models.dart';
import 'reader/chat/chat_seen.dart';
import 'reader/chat/chat_sheet.dart';
import 'reader/comments/comment_models.dart';
import 'reader/comments/comment_service.dart';
import 'reader/comments/comment_sheet.dart';
import 'reader/comments/page_comments.dart';
import 'reader/comments/reply_notice.dart';
import 'reader/copies/epub_check.dart';
import 'reader/copies/own_copies.dart';
import 'reader/copies/own_copy_page.dart';
import 'reader/copies/text_map.dart';
import 'reader/history/go_back_sheet.dart';
import 'reader/history/history_models.dart';
import 'reader/history/history_service.dart';
import 'reader/history/moved_bar.dart';
import 'reader/places/places.dart';
import 'reader/places/places_sheet.dart';
import 'reader/progress/progress_service.dart';
import 'reader/saved/saved_copy_service.dart';
import 'package:deer_bookclub_app/screens/bookclub/completion/book_completion_service.dart';
import 'package:deer_bookclub_app/screens/bookclub/completion/rating_page.dart';
import 'package:deer_bookclub_app/screens/streak/streak_flow.dart';
import 'reader/saved/save_copy_sheet.dart';
import 'package:deer_bookclub_app/services/ad_gate.dart';
import 'package:deer_bookclub_app/services/reading_time_service.dart';

int totalChars = 0;

class EpubReaderPage extends StatefulWidget {
  final Book book;
  final String? openThreadId; // set when opened from a notification
  final bool savedCopy; // opened from the phone: read-only, no live data

  const EpubReaderPage({super.key, required this.book, this.openThreadId, this.savedCopy = false,});

  @override
  State<EpubReaderPage> createState() => _EpubReaderPageState();
}

class _EpubReaderPageState extends State<EpubReaderPage> with WidgetsBindingObserver{
  static const String _footerKey = 'epub_footer_mode';

  final GlobalKey<ScaffoldState> _scaffoldKey = GlobalKey<ScaffoldState>();

  // book content
  List<ReaderChapter> _chapters = [];
  List<TocNode> _toc = [];
  List<ReaderPage> _pages = [];

  // Comments and progress are shared as positions in the club's text. Here
  // they are always positions in the copy on this phone.
  late CopyMap _map;

  CommentThread _toCopy(CommentThread t) {
    if (_map.isSame) return t;
    final at = _map.locate(t.start, t.end, t.quote);
    return CommentThread(
      id: t.id,
      start: at.start,
      end: at.end,
      quote: t.quote,
      createdBy: t.createdBy,
      count: t.count,
      afterChapter: t.afterChapter,
    );
  }

  double _clubProgress(double mine) => _map.isSame || mine >= 0.999
      ? mine
      : _map.toClub((mine * _totalChars).round()) / _map.clubLength;

  double _myProgress(double club) => _map.isSame || club >= 0.999
      ? club
      : _map.toCopy((club * _map.clubLength).round()) / _totalChars;

  // paging
  PageController? _pageController;
  Size? _pagedSize;
  bool _parsed = false;
  bool _paginating = false;
  int _version = 0;
  int _currentPage = 0;
  int _anchorChar = 0; // where the reader is, measured in characters

  // settings (font, colors, brightness...)
  // The settings are already in memory, so the first frame has the right
  // colours. The app's mode when the book was opened decides which are used.
  final bool _dark = AppTheme.isDark;
  late ReaderSettings _settings = switch (AppTheme.prefs) {
    final p? => ReaderSettings.read(p, dark: _dark),
    null => ReaderSettings(
        theme: _dark ? ReaderTheme.dark : ReaderTheme.light),
  };
  ReaderSettings? _laidOut; // the settings the current pages were built with
  Timer? _relayoutTimer;

  // bars + footer
  bool _barsVisible = true;
  Timer? _hideTimer;
  FooterMode _footerMode = FooterMode.pageOfTotal;

  // bookmarks + highlights
  List<ReaderBookmark> _bookmarks = [];
  List<ReaderHighlight> _highlights = [];

  // text selection bookkeeping (so a tap that dismisses a selection
  // doesn't also flip the page or toggle the bars)
  bool _selectionActive = false;
  double _lastDownX = 0;
  // search: the word to highlight on the page, and the last thing typed
  ({int start, int end})? _searchHit;
  String _lastQuery = '';
  // reading progress (0..1), saved to the bookclub
  int _totalChars = 0;
  double _furthest = 0; // furthest point reached
  double _uploaded = 0; // what the database already has
  Timer? _progressTimer;
  // opening a comment from a notification without moving your place
  String? _pendingThreadId;
  bool _threadsLoaded = false;
  bool _peeking = false;
  bool _finishedPending = false;
  bool _exiting = false;
  bool get _saved => widget.savedCopy;
  SavedCopyData? _savedData;
  int? _peekReturnPage;
  // looking at pages past my place, after a jump: nothing counts as read, and
  // _anchorChar stays at my place
  bool _looking = false;
  bool _lookingCard = false; // the whole card, or only the small button
  bool _jumping = false; // the page is changing without being turned
  bool _scrubbing = false; // a finger is on the slider
  // going back to an earlier day
  _Moved? _moved; // the last time, while it can be undone
  bool _moving = false; // the new place is being saved
  Future<void> _saving = Future.value(); // progress on its way to the club
  // comments (shared with the bookclub)
  List<CommentThread> _threads = [];
  RealtimeChannel? _commentChannel;
  Timer? _threadReload;
  // answers to my comments that came in while reading, shown one at a time
  final List<ReaderReply> _replies = [];
  RealtimeChannel? _replyChannel;
  // where everyone in the club is
  ClubPlaces? _places;
  DateTime? _placesAt; // when that was asked
  String? _openThread; // whose comments are on screen now
  // the same comments as one chat
  final ValueNotifier<ChatView> _chat = ValueNotifier(const ChatView([], 0));
  late final ChatSeen _chatSeen = ChatSeen(_bookId);
  // the conversations on screen in a chat, so that they don't count as new
  bool Function(CommentThread)? _inChat;
  // the chats after each chapter
  List<BookSection> _sections = [];
  final ValueNotifier<ChatView> _chapterChat =
      ValueNotifier(const ChatView([], 0));
  BookSection? _chapterOpen;
  final ValueNotifier<List<ChapterJoin>> _joins = ValueNotifier(const []);
  final ValueNotifier<ChapterJoin?> _arrived = ValueNotifier(null);
  RealtimeChannel? _joinChannel;

  bool get _personal => widget.book.id == null;
  bool get _shared => !_personal && !_saved; // my progress is the club's too

  String get _bookId {
    if (!_personal) return widget.book.id!;
    return Places.localId(widget.book.path);
  }

  String get _posKey => Places.posKey(_bookId);

  // String get _bookId => '${widget.book.id}';
  // String get _posKey => 'epub_pos_${widget.book.id}';

  // counts the minutes really read; a saved copy counts like a personal book
  late final _clock =
      ReadingClock(bookId: _personal || _saved ? null : _bookId);

  @override
  void initState() {
    super.initState();
    _pendingThreadId = widget.openThreadId;
    WidgetsBinding.instance.addObserver(this);
    _openBook();
    _restartHideTimer();
    if (!_saved && !_personal) {
      _commentChannel =
          CommentService.watchBook(_bookId, _scheduleThreadReload);
      _replyChannel = CommentService.watchReplies(_bookId, _onReply);
      _loadPlaces();
      _joinChannel = ChapterJoin.watch(_bookId, _onJoin);
      _loadJoins();
    }
  }

  @override
  void dispose() {
    ReadingTimeService.add(_clock.stop(reached: _shared ? _furthest : null));
    _hideTimer?.cancel();
    _relayoutTimer?.cancel();
    _saveProgress();
    _pageController?.dispose();
    _threadReload?.cancel();
    _chat.dispose();
    _chapterChat.dispose();
    _joins.dispose();
    _arrived.dispose();
    CommentService.stopWatching(_joinChannel);
    CommentService.stopWatching(_commentChannel);
    CommentService.stopWatching(_replyChannel);
    WidgetsBinding.instance.removeObserver(this);
    _keepMove();
    _flushProgress();
    super.dispose();
  }

  // ----------------------------------------------------------------
  // BARS
  // ----------------------------------------------------------------

  void _restartHideTimer() {
    _hideTimer?.cancel();
    _hideTimer = Timer(ReaderConfig.barAutoHide, () {
      if (mounted && _barsVisible) setState(() => _barsVisible = false);
    });
  }

  void _toggleBars() {
    if (_barsVisible) {
      _hideTimer?.cancel();
      setState(() => _barsVisible = false);
    } else {
      setState(() => _barsVisible = true);
      _loadPlaces();
      _restartHideTimer();
    }
  }

  Future<void> _cycleFooter() async {
    setState(() {
      _footerMode =
          FooterMode.values[(_footerMode.index + 1) % FooterMode.values.length];
    });
    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt(_footerKey, _footerMode.index);
  }

  // ----------------------------------------------------------------
  // TAPS
  // ----------------------------------------------------------------

  /// One place that decides what a tap on the page does.
  void _handleTap(double dx) {
    if (_searchHit != null) setState(() => _searchHit = null);
    // a tap while text is selected only dismisses the selection
    if (_selectionActive) {
      _selectionActive = false;
      FocusManager.instance.primaryFocus?.unfocus();
      return;
    }
    // No unfocus here: the tapped paragraph is only just asking for focus, and
    // cancelling that leaves Flutter's selection pin on screen for good. It
    // removes the pin itself when the focus later moves on.

    final width = MediaQuery.of(context).size.width;
    final x = dx / width;
    if (x < 0.25) {
      _flip(-1);
    } else if (x > 0.75) {
      _flip(1);
    } else {
      _toggleBars(); // tap the middle: show / hide the bars
    }
  }

  // ----------------------------------------------------------------
  // HIGHLIGHTS
  // ----------------------------------------------------------------

  void _addHighlight(int start, int end, int colorIndex, String text) {
    final h = ReaderHighlight(
      id: DateTime.now().microsecondsSinceEpoch.toString(),
      start: start,
      end: end,
      colorIndex: colorIndex,
      text: text,
      createdAt: DateTime.now(),
    );
    setState(() => _highlights = applyHighlight(_highlights, h));
    HighlightStore.save(_bookId, _highlights);
  }

  void _recolorHighlight(ReaderHighlight h, int colorIndex) {
    setState(() {
      _highlights = [
        for (final x in _highlights)
          x.id == h.id ? x.copyWith(colorIndex: colorIndex) : x,
      ];
    });
    HighlightStore.save(_bookId, _highlights);
  }

  void _deleteHighlight(ReaderHighlight h) {
    setState(() => _highlights = _highlights.where((x) => x.id != h.id).toList());
    HighlightStore.save(_bookId, _highlights);
  }

    void _openHighlightSheet(ReaderHighlight h) {
    // a highlight with a note opens the note editor straight away
    if (h.hasNote) {
      _openNoteSheet(h);
      return;
    }
    showHighlightSheet(
      context: context,
      palette: _settings.palette,
      highlight: h,
      onColor: (i) => _recolorHighlight(h, i),
      onAddNote: () => _openNoteSheet(h),
      onDelete: () => _deleteHighlight(h),
    );
  }

  void _openNoteSheet(ReaderHighlight h) {
    showNoteSheet(
      context: context,
      palette: _settings.palette,
      highlight: h,
      onColor: (i) => _recolorHighlight(h, i),
      onSave: (text) => _saveNote(h.id, text),
    );
  }

  void _saveNote(String id, String text) {
    setState(() {
      _highlights = [
        for (final x in _highlights)
          x.id == id
              ? (text.isEmpty ? x.copyWith(clearNote: true) : x.copyWith(note: text))
              : x,
      ];
    });
    HighlightStore.save(_bookId, _highlights);
  }

  /// From the selection menu: highlight in yellow, then open the note editor.
  void _addHighlightWithNote(int start, int end, String text) {
    final h = ReaderHighlight(
      id: DateTime.now().microsecondsSinceEpoch.toString(),
      start: start,
      end: end,
      colorIndex: 0,
      text: text,
      createdAt: DateTime.now(),
    );
    setState(() => _highlights = applyHighlight(_highlights, h));
    HighlightStore.save(_bookId, _highlights);
    _openNoteSheet(h);
  }

  // ----------------------------------------------------------------
  // COMMENTS
  // ----------------------------------------------------------------

  Future<void> _loadThreads({int attempt = 0}) async {
    if (_personal || !_parsed) return; // pagination loads them
    if (_saved) {
      _savedData ??= await SavedCopyService.load(_bookId);
      if (!mounted) return;
      setState(() =>
          _threads = [...?_savedData?.threads.map(_toCopy)]);
      _threadsLoaded = true;
      _updateChat();
      _tryOpenPending();
      return;
    }
    try {
      final list = await CommentService.loadThreads(_bookId);
      debugPrint('COMMENT THREADS LOADED: ${list.length}');
      if (!mounted) return;
      setState(() => _threads = [...list.map(_toCopy)]);
      _threadsLoaded = true;
      _updateChat();
      _tryOpenPending();
    } catch (e) {
      debugPrint('COMMENT THREADS ERROR (attempt $attempt): $e');
      // try again a few times, in case the connection or session
      // wasn't ready yet
      if (attempt < 3 && mounted) {
        await Future.delayed(Duration(seconds: 2 * (attempt + 1)));
        if (mounted) _loadThreads(attempt: attempt + 1);
      }
    }
  }
  // Future<void> _loadThreads() async {
  //   try {
  //     final list = await CommentService.loadThreads(_bookId);
  //     debugPrint('COMMENT THREADS LOADED: ${list.length}');
  //     if (!mounted) return;
  //     setState(() => _threads = list);
  //   } catch (e) {
  //     debugPrint('COMMENT THREADS ERROR: $e');
  //     if (!mounted) return;
  //     ScaffoldMessenger.of(context).showSnackBar(
  //       SnackBar(content: Text('Comments: $e')),
  //     );
  //   }
  // }

  // Future<void> _loadThreads() async {
  //   try {
  //     final list = await CommentService.loadThreads(_bookId);
  //     if (!mounted) return;
  //     setState(() => _threads = list);
  //   } catch (e) {
  //     debugPrint('COMMENT THREADS ERROR: $e');
  //   }
  // }

  void _scheduleThreadReload() {
    _threadReload?.cancel();
    _threadReload = Timer(const Duration(milliseconds: 400), _loadThreads);
  }

  /// From the selection menu: comment on the selected passage.
  void _commentOnSelection(int start, int end, String text) {
    if (_saved) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('This is a saved copy. Comments are read-only.')),
      );
      return;
    }
    // overlapping an existing conversation joins it
    CommentThread? existing;
    for (final t in _threads) {
      if (!t.chatOnly && t.start < end && t.end > start) {
        existing = t;
        break;
      }
    }
    _showThread(
      thread: existing,
      draft: existing == null ? (start: start, end: end, quote: text) : null,
    );
  }

  Future<void> _showThread({
    CommentThread? thread,
    ({int start, int end, String quote})? draft,
    ReaderReply? reply, // opened from its notice
  }) async {
    final clubId = widget.book.bookclubId ?? '';
    if (!_saved && clubId.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Comments need a bookclub book.')),
      );
      return;
    }

    _hideTimer?.cancel();
    _openThread = thread?.id;
    await showCommentSheet(
      context: context,
      palette: _settings.palette,
      bookId: _bookId,
      bookclubId: clubId,
      thread: thread,
      subtitle: reply == null ? null : _whereIs(thread!),
      newComment: reply?.commentId,
      draft: draft == null
          ? null
          : (
              start: _map.toClub(draft.start),
              end: math.max(_map.toClub(draft.start) + 1, _map.toClub(draft.end)),
              quote: draft.quote,
            ),
      readOnly: _saved,
      offline: _saved && thread != null ? _savedData?.comments[thread.id] : null,
    );
    // final clubId = widget.book.bookclubId;
    // if (clubId == null || clubId.isEmpty) {
    //   ScaffoldMessenger.of(context).showSnackBar(
    //     const SnackBar(content: Text('Comments need a bookclub book.')),
    //   );
    //   return;
    // }

    // _hideTimer?.cancel();
    // await showCommentSheet(
    //   context: context,
    //   palette: _settings.palette,
    //   bookId: _bookId,
    //   bookclubId: clubId,
    //   thread: thread,
    //   draft: draft,
    // );
    _openThread = null;
    if (mounted) {
      _restartHideTimer();
      await _loadThreads(); // refresh icons and counts
      if (!mounted) return;
      // just read, so the chat button doesn't count them as new
      await _chatSeen.mark(_threads.where((t) => t.id == thread?.id));
      if (mounted) setState(() {});
    }
  }

  // ---- the chat ----

  bool get _hasChat =>
      !_personal && (_saved || (widget.book.bookclubId ?? '').isNotEmpty);

  /// After the comments changed.
  Future<void> _updateChat() async {
    final seen = _visibleThreads
      ..sort((a, b) =>
          a.start != b.start ? a.start - b.start : a.id.compareTo(b.id));
    final shown = {for (final t in seen) t.id};
    final open = _chapterOpen;
    if (open != null) {
      _chapterChat.value = ChatView([
        for (final t in seen)
          if (_isIn(open, t)) t,
      ], 0);
    }
    _chat.value = ChatView(
      seen,
      _threads.fold(0, (n, t) => shown.contains(t.id) ? n : n + t.count),
    );
    if (_saved) return;
    await _chatSeen.load(seen);
    await _chatSeen.lower(_threads);
    await _chatSeen.mark([
      for (final t in seen)
        if (_inChat?.call(t) == true ||
            // I just started it myself
            (t.createdBy == CommentService.myId && !_chatSeen.knows(t)))
          t,
    ]);
    if (mounted) setState(() {});
  }

  /// Where a chat message goes that answers nobody: the last paragraph of my
  /// page. Back on an older page it is still the page I got to, so that it
  /// can't give anything away; on a page ahead it is that one.
  ChatSpot _chatSpot() {
    final page = math.max(_currentPage, _reachedPage);
    final items = _pages[page].items;
    final last = items.lastWhere(
      (i) => !i.heading && i.text.trim().isNotEmpty,
      orElse: () => items.last,
    );
    final end = _pageEnd(page);
    final start = _map.toClub(last.startChar);
    return (
      page: page,
      start: start,
      end: math.max(start + 1, _map.toClub(last.startChar + last.text.length)),
      thread: _threads
          .where((t) =>
              t.chatOnly &&
              !t.afterChapter &&
              t.start >= last.startChar &&
              t.start < end)
          .firstOrNull,
      ahead: page > _reachedPage,
    );
  }

  Future<void> _openChat() async {
    _hideTimer?.cancel();
    _inChat = (_) => true;
    _updateChat();
    await showChatSheet(
      context: context,
      palette: _settings.palette,
      bookId: _bookId,
      bookclubId: widget.book.bookclubId ?? '',
      view: _chat,
      pageOf: _pageOf,
      here: _chatSpot,
      refresh: _loadThreads,
      onOpenThread: (t) => _showThread(thread: t),
      chapterOf: (t) => _chapterEndingAt(t.start)?.heading ?? 'Chapter',
      onOpenChapter: (t) async {
        final s = _chapterEndingAt(t.start);
        if (s != null) await _openChapter(s);
      },
      offline: _saved ? _savedData?.comments ?? const {} : null,
    );
    _inChat = null;
    if (mounted) _restartHideTimer();
  }

  // ---- the chat after a chapter ----

  Future<void> _loadJoins() async {
    final joins = await ChapterJoin.load(_bookId);
    if (mounted && joins != null) setState(() => _joins.value = joins);
  }

  void _onJoin(ChapterJoin join) {
    if (!mounted) return;
    setState(() => _joins.value = [
          for (final j in _joins.value)
            if (j.userId != join.userId || j.at != join.at) j,
          join,
        ]);
    _arrived.value = join;
  }

  /// The chapter that ends at [at] in this copy. Another copy of the book can
  /// put that a few characters away.
  BookSection? _chapterEndingAt(int at) {
    BookSection? best;
    for (final s in _sections) {
      if (best == null || (s.end - 1 - at).abs() < (best.end - 1 - at).abs()) {
        best = s;
      }
    }
    return best;
  }

  bool _isIn(BookSection s, CommentThread t) => t.afterChapter
      ? identical(_chapterEndingAt(t.start), s)
      : t.start >= s.start && t.start < s.end;

  bool _joined(BookSection s, ChapterJoin j) =>
      identical(_chapterEndingAt(_map.toCopy(j.at)), s);

  Future<void> _openChapter(BookSection s) async {
    _hideTimer?.cancel();
    final before = _inChat;
    final at = _map.toClub(s.end - 1);
    _chapterOpen = s;
    _inChat = (t) => _isIn(s, t);
    _updateChat();
    // who doesn't show friends where they are isn't announced either
    if (!_saved && (_places?.showMe ?? true)) {
      final joined =
          _joins.value.any((j) => j.mine && _joined(s, j));
      if (!joined) ChapterJoin.add(_bookId, at).then((_) => _loadJoins());
    }
    await showChatSheet(
      context: context,
      palette: _settings.palette,
      bookId: _bookId,
      bookclubId: widget.book.bookclubId ?? '',
      view: _chapterChat,
      pageOf: _pageOf,
      here: () => (
        page: Paginator.pageForChar(_pages, s.end - 1),
        start: at,
        end: at, // no length: see CommentThread.endsChapter
        thread: _threads
            .where((t) => t.afterChapter && _isIn(s, t))
            .firstOrNull,
        ahead: false,
      ),
      refresh: _loadThreads,
      onOpenThread: (t) => _showThread(thread: t),
      chapter: ChapterChat(
        name: s.name,
        heading: s.heading,
        joins: _joins,
        arrived: _arrived,
        isHere: (j) => _joined(s, j),
      ),
      offline: _saved ? _savedData?.comments ?? const {} : null,
    );
    _chapterOpen = null;
    _inChat = before;
    if (mounted) _restartHideTimer();
  }

  /// The chapter that [page] is the last page of, once I've read that far.
  BookSection? _finishedOn(int page) {
    if (!_hasChat || _settings.comments == CommentView.hide || _looking) {
      return null;
    }
    // the next page too, so that it is there while the page turns
    if (page > _reachedPage + 1) return null;
    for (final s in _sections) {
      if (Paginator.pageForChar(_pages, s.end - 1) != page) continue;
      final talked = _threads.any((t) => t.afterChapter && _isIn(s, t));
      return _saved && !talked ? null : s;
    }
    return null;
  }

  /// Empty space under the text of a chapter's last page.
  double _roomOn(int page, BookSection s) {
    final size = _pagedSize;
    // the next chapter starts on the same page
    if (size == null || _pageEnd(page) < s.end) return 0;
    if (!s.last && _pageStart(page + 1) != s.end) return 0;
    return size.height -
        ReaderConfig.topPad -
        ReaderConfig.footerHeight -
        _pages[page].height;
  }

  ChapterEnd _chapterEnd(int page, BookSection s) {
    final here = [
      for (final j in _joins.value)
        if (_joined(s, j)) j,
    ];
    final others = [
      for (final j in here)
        if (!j.mine) j,
    ];
    final names = [for (final j in others) j.name];
    final who = switch (names.length) {
      0 => null,
      1 => names[0],
      2 => '${names[0]} and ${names[1]}',
      _ => '${names[0]}, ${names[1]} and ${names.length - 2} more',
    };
    final talked =
        _threads.any((t) => t.afterChapter && t.count > 0 && _isIn(s, t));
    final verb = names.length == 1 ? 'is' : 'are';

    // the friend who is closest to finishing it too
    final first = Paginator.pageForChar(_pages, s.start);
    PlacedReader? next;
    for (final r in _everyone) {
      final at = r.page;
      if (r.who.mine || at == null || at < first || at >= page) continue;
      if (next == null || at > next.page!) next = r;
    }
    final left = next == null ? 0 : page - next.page!;
    return ChapterEnd(
      palette: _settings.palette,
      name: s.name,
      faces: [for (final j in others.take(3)) j.avatar],
      about: [
        if (_saved)
          'Your club talked about it.'
        else if (who != null)
          talked ? '$who $verb talking about it.' : '$who $verb in the chat.'
        else
          talked
              ? 'Your club is talking about it.'
              : 'Be the first to talk about it.',
        if (next != null)
          '${next.who.name} has $left ${left == 1 ? 'page' : 'pages'} to go.',
      ].join(' '),
      button: _saved
          ? 'Read the chapter chat'
          : here.length > others.length
              ? 'Open the chapter chat'
              : 'Join the chapter chat',
      onChat: () => _openChapter(s),
      onNext: s.last || page == _pages.length - 1 ? null : () => _flip(1),
    );
  }

  // ---- replies to my comments ----

  void _onReply(ReaderReply reply) {
    // already looking at that conversation, where it just appeared
    if (!mounted || reply.threadId == _openThread) return;
    setState(() {
      // of several answers waiting in one conversation, only the latest shows
      for (var i = _replies.length - 1; i > 0; i--) {
        if (_replies[i].threadId == reply.threadId) _replies.removeAt(i);
      }
      _replies.add(reply);
    });
  }

  /// The reply to tell about now, if the book is open and its thread is known.
  ({ReaderReply reply, CommentThread thread})? get _replyNotice {
    if (_pages.isEmpty || !_threadsLoaded) return null;
    if (_settings.comments == CommentView.hide) return null;
    for (final r in _replies) {
      for (final t in _threads) {
        if (t.id == r.threadId && _canSee(t)) return (reply: r, thread: t);
      }
    }
    return null;
  }

  int _pageOf(CommentThread t) => Paginator.pageForChar(_pages, t.start);

  String _whereIs(CommentThread t) {
    final page = _pageOf(t);
    return page == _currentPage
        ? 'Page ${page + 1}'
        : 'Page ${page + 1}. Your book stays on page ${_currentPage + 1}';
  }

  /// Opens the conversation over the page being read; the book doesn't move.
  void _viewReply(ReaderReply reply, CommentThread thread) {
    final seen = [
      for (final r in _replies)
        if (r.threadId == thread.id) r.id,
    ];
    setState(() => _replies.removeWhere((r) => r.threadId == thread.id));
    CommentService.markRepliesRead(seen);
    _showThread(thread: thread, reply: reply);
  }

  // ---- where everyone is ----

  /// Asks again when the bars come up, but not more than once in 30 seconds.
  Future<void> _loadPlaces() async {
    if (_saved || _personal) return;
    final now = DateTime.now();
    final last = _placesAt;
    if (last != null && now.difference(last).inSeconds < 30) return;
    _placesAt = now;
    final places = await ClubPlaces.load(_bookId);
    // offline: keep showing where they were
    if (mounted && places != null) setState(() => _places = places);
  }

  Future<bool> _setShowMe(bool on) async {
    try {
      await ClubPlaces.setShowMe(widget.book.bookclubId!, on);
      if (mounted) {
        setState(() => _places = ClubPlaces(_places!.everyone, on));
      }
      return true;
    } catch (e) {
      debugPrint('SHOW PLACE ERROR: $e');
      return false;
    }
  }

  /// Everyone on this phone's pages. I am where I really am now.
  List<PlacedReader> get _everyone {
    if (_pages.isEmpty) return const [];
    return [
      for (final who in _places?.everyone ?? const <ReaderPlace>[])
        if (who.mine)
          (who: who, page: _reachedPage, part: _furthest)
        else
          (
            who: who,
            page: who.finished
                ? _pages.length - 1
                : who.progress <= 0
                    ? null
                    : _pageAt(_myProgress(who.progress)),
            part: who.finished ? 1.0 : who.progress,
          ),
    ];
  }

  /// The page that ends at this part of the book.
  int _pageAt(double part) => Paginator.pageForChar(
      _pages, math.max(0, (part * _totalChars).round() - 1));

  Future<void> _showPlaces() async {
    _hideTimer?.cancel();
    await showPlacesSheet(
      context: context,
      palette: _settings.palette,
      everyone: _everyone,
      chapterOf: _sectionTitle,
      showMe: _places?.showMe ?? true,
    );
    if (mounted) _restartHideTimer();
  }

  // ---- "just a hint" ----

  Widget? _commentHint(int page, ReaderPalette p) {
    if (_settings.comments != CommentView.hint) return null;
    final start = _pageStart(page);
    final end = _pageEnd(page);
    final here = _visibleThreads
        .where((t) =>
            !t.chatOnly && t.end > start && t.start < end && t.count > 0)
        .toList()
      ..sort((a, b) => a.start.compareTo(b.start));
    if (here.isEmpty) return null;
    final people = {
      for (final who in _places?.everyone ?? const <ReaderPlace>[]) who.id: who,
    };
    return CommentHint(
      count: here.fold(0, (sum, t) => sum + t.count),
      faces: [
        for (final id in {for (final t in here) t.createdBy})
          if (people[id] case final who?) who.avatar,
      ].take(2).toList(),
      palette: p,
      onTap: () async {
        final thread = here.length == 1
            ? here.single
            : await pickPageThread(context: context, palette: p, threads: here);
        if (thread != null && mounted) _showThread(thread: thread);
      },
    );
  }

  Future<void>? _dayLog;

  Future<void> _recordDay() async {
    try {
      await Supabase.instance.client
          .rpc('log_personal_reading')
          .timeout(const Duration(seconds: 8));
    } catch (e) {
      debugPrint('PERSONAL STREAK ERROR: $e');
      _dayLog = null; // try again on the next page turn
    }
  }

  /// Leaving the reader: ad (every time), streak, rating, then "save a copy".
  Future<void> _exitReader() async {
    if (_exiting) return;
    _exiting = true;
    ReadingTimeService.add(_clock.stop(reached: _shared ? _furthest : null)); // the ad isn't reading
    try {
      if (!_saved && !_personal) await _flushProgress();

      if (mounted) {
        try {
          await AdGate.show(context);
        } catch (e) {
          debugPrint('AD ERROR: $e'); // a broken ad never blocks leaving
        }
      }

      if (_personal && _dayLog != null) {
        await _dayLog;
        if (mounted) await StreakFlow.afterReading(context);
      }

      if (!_saved && !_personal) {
        if (mounted) await StreakFlow.afterReading(context);
        if (mounted && _finishedPending) {
          _finishedPending = false;
          await _promptRating();
          if (mounted) await _offerSaveCopy();
        }
      }
    } catch (e) {
      debugPrint('EXIT FLOW ERROR: $e');
    }
    _exiting = false;
    if (mounted) Navigator.of(context).pop();
  }

  /// Only when everyone has finished; otherwise the bookclub page asks later.
  Future<void> _offerSaveCopy() async {
    final status = await BookCompletionService.bookStatus(_bookId);
    if (status != 'completed' || !mounted) return;
    final prefs = await SharedPreferences.getInstance();
    final key = 'save_asked_$_bookId';
    if (prefs.getBool(key) ?? false) return;
    await prefs.setBool(key, true);
    if (await SavedCopyService.isSaved(_bookId) || !mounted) return;
    await showSaveCopySheet(context, widget.book);
  }

  // ----------------------------------------------------------------
  // SEARCH
  // ----------------------------------------------------------------

  Future<void> _openSearch() async {
    _hideTimer?.cancel();
    final result = await Navigator.push<SearchResult>(
      context,
      MaterialPageRoute(
        builder: (_) => ReaderSearchPage(
          palette: _settings.palette,
          chapters: _chapters,
          pages: _pages,
          sectionOf: _sectionTitle,
          initialQuery: _lastQuery,
          onQuery: (q) => _lastQuery = q,
        ),
      ),
    );

    if (!mounted) return;
    if (result == null) {
      _restartHideTimer();
      return;
    }

    // go to the page and mark the word, with the bars out of the way
    final page = Paginator.pageForChar(_pages, result.start);
    setState(() {
      _searchHit = (start: result.start, end: result.end);
      _barsVisible = false;
    });
    _jumpTo(page);
  }

  // ----------------------------------------------------------------
  // READING PROGRESS
  // ----------------------------------------------------------------

    double _progressOfPage(int page) {
      if (_totalChars <= 0 || _pages.isEmpty || page >= _pages.length) return 0;
      if (page == _pages.length - 1) return 1.0; // last page = finished
      final last = _pages[page].items.last;
      final end = last.startChar + last.text.length;
      return (end / _totalChars).clamp(0.0, 1.0);
    }

    double _progressBefore(int page) => page < 1 ? 0 : _progressOfPage(page - 1);

    void _trackProgress(int page) {
      if (_saved || _personal) return;
      final p = _progressOfPage(page);
      if (p > _furthest && mounted) setState(() => _furthest = p);
      if (_furthest <= _uploaded && _uploaded > 0) return;
      _progressTimer?.cancel();
      _progressTimer = Timer(const Duration(seconds: 2), _flushProgress);
    }

    // void _trackProgress(int page) {
    //   final p = _progressOfPage(page);
    //   if (p <= _furthest && _uploaded > 0) return;
    //   if (p > _furthest) _furthest = p;
    //   _progressTimer?.cancel();
    //   _progressTimer = Timer(const Duration(seconds: 2), _flushProgress);
    // }

  Future<void> _promptRating() async {
    if (_saved || !mounted) return;
    final prefs = await SharedPreferences.getInstance();
    final key = 'rating_asked_$_bookId';
    if (prefs.getBool(key) ?? false) return;
    if (await BookCompletionService.myRating(_bookId) != null) return;
    if (!mounted) return;
    await prefs.setBool(key, true);
    // ignore: use_build_context_synchronously
    await showRatingPage(context, widget.book);
  }

    Future<void> _flushProgress() async {
      if (_saved || !_parsed) return; // never opened: nothing was read
      if (_moving) return; // would put the old progress back
      _progressTimer?.cancel();
      final clubId = widget.book.bookclubId;
      if (clubId == null || clubId.isEmpty) return;
      if (_furthest <= _uploaded && _uploaded > 0) return;

      final value = _furthest;
      try {
        final save = ProgressService.save(
          bookId: _bookId,
          bookclubId: clubId,
          progress: _clubProgress(value),
        );
        _saving = save.catchError((_) {});
        await save;
        if (_moving || value > _furthest) return; // went back since
        _uploaded = value;
        if (value >= 0.999) _finishedPending = true; // rating waits until you leave
        // if (value >= 0.999) _promptRating();
      } catch (e) {
        debugPrint('PROGRESS SAVE ERROR: $e'); // tries again on the next page turn
      }
    }

  // ----------------------------------------------------------------
  // SPOILERS + PEEK MODE
  // ----------------------------------------------------------------

  bool _canSee(CommentThread t) => t.start <= _furthest * _totalChars + 1;

  /// Only comments on parts you have already reached, and your own.
  List<CommentThread> get _visibleThreads => _threads
      .where((t) => _canSee(t) || t.createdBy == CommentService.myId)
      .toList();

  void _tryOpenPending() {
    final id = _pendingThreadId;
    if (id == null || _pages.isEmpty || !_threadsLoaded) return;
    _pendingThreadId = null;

    CommentThread? target;
    for (final t in _threads) {
      if (t.id == id) target = t;
    }
    if (target == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('That comment is no longer available.')),
      );
      return;
    }
    if (!_canSee(target)) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('You haven\'t reached that part of the book yet.'),
        ),
      );
      return;
    }

    final found = target;
    final page = Paginator.pageForChar(_pages, found.start);
    if (page != _currentPage) {
      _peekReturnPage = _currentPage;
      setState(() => _peeking = true);
      _jumpTo(page);
    }
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _showThread(thread: found);
    });
  }

  void _backFromPeek() {
    final page = _peekReturnPage;
    setState(() {
      _peeking = false;
      _peekReturnPage = null;
    });
    if (page != null) _jumpTo(page);
  }

  // ----------------------------------------------------------------
  // BOOKMARKS
  // ----------------------------------------------------------------

  /// The characters a page covers: [start, end)
  int _pageStart(int page) => _pages[page].startChar;
  int _pageEnd(int page) =>
      page + 1 < _pages.length ? _pages[page + 1].startChar : 0x7FFFFFFF;

  bool _isPageBookmarked(int page) {
    if (_pages.isEmpty || page >= _pages.length) return false;
    final start = _pageStart(page);
    final end = _pageEnd(page);
    return _bookmarks.any((b) => b.charOffset >= start && b.charOffset < end);
  }

  /// "Part IV: Goddess · 1" style name for the spot a page is in.
  String _sectionTitle(int page) {
    String result = '';
    void walk(List<TocNode> nodes, String parent) {
      for (final n in nodes) {
        if (Paginator.pageForChar(_pages, n.charOffset!) <= page) {
          result = parent.isEmpty ? n.title : '$parent · ${n.title}';
        }
        walk(n.children, n.title);
      }
    }

    walk(_toc, '');
    return result;
  }

  void _toggleBookmark() {
    if (_pages.isEmpty) return;
    final page = _currentPage;
    final start = _pageStart(page);
    final end = _pageEnd(page);

    final existing = _bookmarks
        .where((b) => b.charOffset >= start && b.charOffset < end)
        .toList();

    setState(() {
      if (existing.isNotEmpty) {
        _bookmarks.removeWhere(existing.contains);
      } else {
        var excerpt = _pages[page].items.first.text.trim();
        if (excerpt.length > 90) excerpt = '${excerpt.substring(0, 90)}…';

        _bookmarks.add(ReaderBookmark(
          id: DateTime.now().millisecondsSinceEpoch.toString(),
          charOffset: start,
          section: _sectionTitle(page),
          excerpt: excerpt,
          createdAt: DateTime.now(),
        ));
      }
    });

    BookmarkStore.save(_bookId, _bookmarks);
    _restartHideTimer();
  }

  void _deleteBookmark(ReaderBookmark b) {
    setState(() => _bookmarks.removeWhere((x) => x.id == b.id));
    BookmarkStore.save(_bookId, _bookmarks);
  }

  // ----------------------------------------------------------------
  // SETTINGS
  // ----------------------------------------------------------------

  Future<void> _openSettings() async {
    _hideTimer?.cancel();
    await showReaderSettings(
      context: context,
      initial: _settings,
      onChanged: _applySettings,
      club: !_personal,
      showMe: _places?.showMe,
      onShowMe: _setShowMe,
    );
    if (mounted) _restartHideTimer();
  }

  void _applySettings(ReaderSettings next) {
    setState(() => _settings = next); // colors + brightness change instantly
    next.save(dark: _dark);

    // font / size / spacing change how pages break, so re-measure the book,
    // after a short pause so quick taps on + / - don't each re-measure it
    _relayoutTimer?.cancel();
    _relayoutTimer = Timer(const Duration(milliseconds: 450), () {
      if (!mounted) return;
      final done = _laidOut;
      if (done != null && done.sameLayoutAs(_settings)) return;
      setState(() => _pagedSize = null);
    });
  }

  // ----------------------------------------------------------------
  // LOADING
  // ----------------------------------------------------------------

  Future<void> _openBook() async {
    try {
      // ask for the saved place while the book itself is being prepared
      final savedProgress =
          _personal ? Future.value(0.0) : ProgressService.load(_bookId);
      final epub = await EpubLoader.load(widget.book);
      final (parsed, map) = await EpubCheck.open(epub.bytes, epub.club);
      _map = map;

      if (parsed.chapters.isEmpty) {
        throw Exception('This book has no readable text.');
      }

      await Places.enter(_bookId, map);
      final prefs = await SharedPreferences.getInstance();
      _anchorChar = prefs.getInt(_posKey) ?? 0;
      _footerMode =
          FooterMode.values[(prefs.getInt(_footerKey) ?? 0).clamp(0, 2)];
      _settings = await ReaderSettings.load(dark: _dark);
      _bookmarks = await BookmarkStore.load(_bookId);
      _highlights = await HighlightStore.load(_bookId);
      _totalChars = parsed.chapters.fold<int>(
        0,
        (sum, c) => sum + c.blocks.fold<int>(0, (a, b) => a + b.text.length + 1),
      );
      _furthest = _myProgress(await savedProgress ?? 0);
      CommentService.totalChars = map.clubLength;
      _uploaded = _furthest;

      if (!mounted) return;

      setState(() {
        _chapters = parsed.chapters;
        _toc = parsed.toc;
        _sections = BookSection.of(parsed.chapters, parsed.toc);
        _parsed = true;
      });
    } on NeedsOwnCopy {
      if (!mounted) return;
      final added = await Navigator.push<bool>(
        context,
        MaterialPageRoute(builder: (_) => OwnCopyPage(book: widget.book)),
      );
      if (!mounted) return;
      added == true ? _openBook() : Navigator.pop(context);
    } catch (e, stack) {
      _fail(e, stack);
    }
  }

  void _fail(Object e, StackTrace stack) {
    debugPrint('EPUB LOAD ERROR: $e');
    debugPrint('$stack');
    if (!mounted) return;

    // grab the messenger before popping so it still works afterwards
    final messenger = ScaffoldMessenger.of(context);
    Navigator.pop(context);
    messenger.showSnackBar(
      const SnackBar(content: Text('Could not open this book')),
    );
  }

  Future<void> _paginate(Size size) async {
    if (_paginating || !mounted || _pagedSize == size || _chapters.isEmpty) {
      return;
    }
    _paginating = true;
    final used = _settings;

    try {
      final pages = await Paginator.build(_chapters, size, used);
      if (!mounted) return;

      // reopen at the page that contains the saved position
      final startPage = Paginator.pageForChar(pages, _anchorChar);
      final oldController = _pageController;

      setState(() {
        _pages = pages;
        _laidOut = used;
        // if the settings changed while measuring, go again
        _pagedSize = used.sameLayoutAs(_settings) ? size : null;
        _currentPage = startPage;
        _looking = false; // measured again, so the book is at my place
        _pageController = PageController(initialPage: startPage);
        _version++;
      });

      WidgetsBinding.instance
          .addPostFrameCallback((_) => oldController?.dispose());
      _trackProgress(startPage); // creates your row when you open the book
      _clock.seen(at: _progressBefore(startPage));
      _tryOpenPending();
      _loadThreads(); // refresh comment counts, in case they changed while the book was closed
    } catch (e, stack) {
      _fail(e, stack);
    } finally {
      _paginating = false;
      if (mounted && _pagedSize == null && _pages.isNotEmpty) {
        setState(() {}); // kicks off the next round
      }
    }
  }

  // ----------------------------------------------------------------
  // PROGRESS + NAVIGATION
  // ----------------------------------------------------------------

  Future<void> _saveProgress() async {
    if (_pages.isEmpty) return;
    final part = _personal
        ? _progressOfPage(Paginator.pageForChar(_pages, _anchorChar))
        : null;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt(_posKey, _anchorChar);
    // shown on the homepage
    if (part != null) await prefs.setDouble(Places.partKey(_bookId), part);
  }

  // void _onPageChanged(int index) {
  //   _selectionActive = false;
  //   setState(() {
  //     _currentPage = index;
  //     // leaving the page with the search mark removes it
  //     final hit = _searchHit;
  //     if (hit != null && Paginator.pageForChar(_pages, hit.start) != index) {
  //       _searchHit = null;
  //     }
  //   });
  //   _anchorChar = _pages[index].startChar;
  //   _saveProgress();
  //   _trackProgress(index);
  // }

  void _onPageChanged(int index) {
    // only turning one page forward means the page was read
    _clock.seen(
      at: _progressBefore(index),
      gained: !_peeking && !_looking && !_jumping && index == _currentPage + 1
          ? _progressBefore(index) - _progressBefore(_currentPage)
          : 0,
    );
    _selectionActive = false;
    setState(() {
      _currentPage = index;
      // leaving the page with the search mark removes it
      final hit = _searchHit;
      if (hit != null && Paginator.pageForChar(_pages, hit.start) != index) {
        _searchHit = null;
      }
    });
    if (!_scrubbing) _arrive(index, turned: !_jumping);
  }

  void _flip(int delta) {
    final controller = _pageController;
    if (controller == null || !controller.hasClients) return;

    final target =
        math.max(0, math.min(_pages.length - 1, _currentPage + delta));
    if (target == _currentPage) return;

    controller.animateToPage(
      target,
      duration: const Duration(milliseconds: 260),
      curve: Curves.easeOutCubic,
    );
  }

  /// Any move that isn't turning a page: the slider, a chapter, a search...
  void _jumpTo(int page) {
    final controller = _pageController;
    if (controller == null || !controller.hasClients) return;
    if (page == _currentPage) return;
    _jumping = true;
    controller.jumpToPage(page); // calls _onPageChanged before it returns
    _jumping = false;
  }

  void _startScrub() {
    _hideTimer?.cancel();
    _scrubbing = true;
  }

  /// The pages passed on the way don't matter, only where the finger lifts.
  void _endScrub() {
    _scrubbing = false;
    _arrive(_currentPage, turned: false);
    _restartHideTimer();
  }

  /// Decides what being on [page] means. Turning pages is reading, and so is
  /// going back or to the very next page. A jump past that is only looking.
  void _arrive(int page, {required bool turned}) {
    final counts = !_saved && !_personal; // others have no shared progress
    if (counts && (_looking || !turned) && page > _reachedPage + 1) {
      setState(() {
        _looking = true;
        // out of the way while they look around, back at the last page
        _lookingCard = !turned || page == _pages.length - 1;
        _peeking = false; // both go back to the same place
        _peekReturnPage = null;
      });
      return;
    }
    if (_looking) setState(() => _looking = false);

    // peeking never changes where you'll reopen the book
    if (!_peeking) {
      _anchorChar = _pages[page].startChar;
      _saveProgress();
    }
    _trackProgress(page); // only ever moves forward
    if (_personal && !_saved) _dayLog ??= _recordDay();
  }

  int get _placePage => Paginator.pageForChar(_pages, _anchorChar);

  /// The last page that has been read.
  int get _reachedPage => math.max(
        _placePage,
        _pageAt(_furthest),
      );

  /// "I've read up to here": the page they jumped to becomes their place.
  void _readUpToHere() {
    final before = _furthest;
    ReadingTimeService.add(_clock.stop(reached: before));
    setState(() => _looking = false);
    _anchorChar = _pages[_currentPage].startChar;
    _saveProgress();
    _trackProgress(_currentPage);
    ReadingTimeService.add(_clock.moved(from: before, reached: _furthest));
    _clock.seen(at: _progressBefore(_currentPage));
  }

  // ---- the History tab ----

  Future<BookHistory?> _loadHistory() async {
    await Future<void>.value(); // the side menu is still being built
    await _keepMove(); // so that it is in the list
    if (!mounted) return null;
    setState(() {});
    final data = await HistoryService.load(
      _bookId,
      now: _clock.soFar(reached: _furthest),
    );
    if (data == null || !mounted || _pages.isEmpty) return null;
    return BookHistory.of(data, _HistoryPages(this));
  }

  Future<void> _openDay(BookHistory history, HistoryRow row) async {
    final navigator = Navigator.of(context); // closes the side menu
    if (row.page == _reachedPage) {
      // where I am now
      navigator.pop();
      _jumpTo(row.page);
      return;
    }
    final choice = await showGoBackSheet(
      context: context,
      palette: _settings.palette,
      row: row,
      progress: _furthest,
      open: history.open,
      comments: _settings.comments != CommentView.hide,
    );
    if (choice == null || !mounted) return;
    navigator.pop();
    if (choice == GoBackChoice.go) {
      await _goBackTo(row, history.finishedAt);
    } else if (row.page > _reachedPage) {
      _jumpTo(row.page); // the card there offers the way back
    } else if (row.page != _currentPage) {
      setState(() {
        _peekReturnPage = _looking ? _placePage : _currentPage;
        _peeking = true;
      });
      _jumpTo(row.page);
    }
  }

  Future<void> _goBackTo(HistoryRow row, DateTime? finishedAt) async {
    final before = _Moved(
      page: row.page,
      anchor: _anchorChar,
      furthest: _furthest,
      finishedAt: finishedAt,
      finishedPending: _finishedPending,
    );
    final done = await _moveTo(
      anchor: _pages[row.page].startChar,
      progress: row.part,
      // finished again at the same time as before, if it ever was
      finishedAt: row.part >= 0.999 ? finishedAt ?? row.at : null,
    );
    if (!done || !mounted) return;
    setState(() {
      _finishedPending = false;
      before.entry = _clock.moved(from: before.furthest, reached: _furthest);
      _moved = before;
    });
    if (before.furthest >= 0.999) {
      // ask for a rating again at the real end
      final prefs = await SharedPreferences.getInstance();
      await prefs.remove('rating_asked_$_bookId');
    }
  }

  Future<void> _undoMove() async {
    final before = _moved;
    if (before == null) return;
    setState(() => _moved = null);
    final done = await _moveTo(
      anchor: before.anchor,
      progress: before.furthest,
      finishedAt: before.finishedAt,
    );
    if (!mounted) return;
    setState(() {
      if (done) {
        _finishedPending = before.finishedPending;
      } else {
        _moved = before;
      }
    });
  }

  /// It can't be undone any more, so it goes into the history.
  Future<void> _keepMove() async {
    final entry = _moved?.entry;
    _moved = null;
    if (entry != null) await ReadingTimeService.add(entry);
  }

  /// Saves my place there first, and only then moves the book.
  Future<bool> _moveTo({
    required int anchor,
    required double progress,
    DateTime? finishedAt,
  }) async {
    final messenger = ScaffoldMessenger.of(context);
    ReadingTimeService.add(_clock.stop(reached: _furthest));
    _progressTimer?.cancel();
    _moving = true;
    String? problem;
    try {
      await _saving; // or an older save could come after this one
      final moved = await ProgressService.move(
        bookId: _bookId,
        progress: _clubProgress(progress),
        finishedAt: finishedAt,
      );
      if (!moved) {
        problem = 'Your club finished this book, so your progress stays.';
      }
    } catch (e) {
      debugPrint('PROGRESS MOVE ERROR: $e');
      problem = 'Your place couldn’t move. Check your connection.';
    }
    _moving = false;
    if (!mounted) return false;
    if (problem != null) {
      messenger.showSnackBar(SnackBar(content: Text(problem)));
      _clock.seen(at: _progressBefore(_currentPage));
      return false;
    }
    setState(() {
      _furthest = progress;
      _uploaded = progress;
      _anchorChar = anchor;
      _looking = false;
      _peeking = false;
      _peekReturnPage = null;
      _searchHit = null;
    });
    _jumpTo(_placePage);
    _saveProgress();
    _clock.seen(at: _progressBefore(_placePage));
    _updateChat();
    return true;
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      _loadThreads();
      if (_joinChannel != null) _loadJoins();
      if (_pages.isNotEmpty) {
        _clock.seen(
            at: _progressBefore(_looking ? _placePage : _currentPage));
      }
    }
    if (state == AppLifecycleState.paused) {
      ReadingTimeService.add(_clock.stop(reached: _shared ? _furthest : null));
      _flushProgress();
    }
  }

  // ----------------------------------------------------------------
  // UI
  // ----------------------------------------------------------------

  @override
  Widget build(BuildContext context) {
    final p = _settings.palette;
    // keep the bars up while the book is still loading
    final bool showBar = _barsVisible || _pages.isEmpty;
    final bool bookmarked = _isPageBookmarked(_currentPage);
    final notice = _replyNotice;
    // "Hide them" is for reading without the club, so friends go as well
    final started = [
      if (_settings.comments != CommentView.hide)
        for (final r in _everyone)
          if (r.page != null) r,
    ];
    final friends = [
      for (final r in started)
        if (!r.who.mine) r,
    ];
    final chat = _hasChat && _settings.comments != CommentView.hide;
    final double bottomBar =
        ReaderBottomBar.heightFor(friends: friends.isNotEmpty, chat: chat);
    final looking = _looking && !_scrubbing && _pages.isNotEmpty;
    final String? pillText = looking && !_lookingCard
        ? 'Just looking. Your place: page ${_placePage + 1}'
        : _peeking && _peekReturnPage != null
            ? 'Back to page ${_peekReturnPage! + 1}'
            : null;
    final double topInset = MediaQuery.of(context).padding.top;

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, result) {
        if (!didPop) _exitReader();
      },
      child: Scaffold(
        key: _scaffoldKey,
        resizeToAvoidBottomInset: false, // keyboard must not resize the page
        backgroundColor: p.background,
        endDrawer: _pages.isEmpty
            ? null
            : ReaderDrawer(
                palette: p,
                toc: _toc,
                pages: _pages,
                currentPage: _currentPage,
                bookmarks: _bookmarks,
                highlights: _highlights,
                sectionOf: _sectionTitle,
                onDeleteBookmark: _deleteBookmark,
                onDeleteHighlight: _deleteHighlight,
                everyone: started,
                loadHistory: _shared ? _loadHistory : null,
                onHistory: _openDay,
                onPlaces: () {
                  Navigator.pop(context);
                  _showPlaces();
                },
                onOpenPage: (page) {
                  Navigator.pop(context);
                  _jumpTo(page);
                },
              ),
        endDrawerEnableOpenDragGesture: false, // never fights page swipes
        body: Stack(
          children: [
            Positioned.fill(
              child: SafeArea(
                child: !_parsed
                    ? _buildLoader('Opening book…', p)
                    : _buildReader(p),
              ),
            ),

            if (pillText != null)
              Positioned(
                left: 12,
                right: 12,
                bottom: MediaQuery.of(context).padding.bottom +
                    (showBar ? bottomBar + 20 : 84),
                child: Center(
                  child: GestureDetector(
                    onTap: looking
                        ? () => setState(() => _lookingCard = true)
                        : _backFromPeek,
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 16, vertical: 10),
                      decoration: BoxDecoration(
                        color: p.accent(context),
                        borderRadius: BorderRadius.circular(24),
                        boxShadow: const [
                          BoxShadow(color: Colors.black38, blurRadius: 8),
                        ],
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                              looking
                                  ? Icons.visibility_outlined
                                  : Icons.undo_rounded,
                              color: Colors.white, size: 18),
                          const SizedBox(width: 8),
                          Flexible(
                            child: Text(
                              pillText,
                              style: GoogleFonts.figtree(
                                color: Colors.white,
                                fontWeight: FontWeight.w600,
                                fontSize: 13,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),

            if (looking && _lookingCard)
              AnimatedPositioned(
                duration: ReaderConfig.barAnimation,
                curve: Curves.easeOutCubic,
                left: 12,
                right: 12,
                bottom: MediaQuery.of(context).padding.bottom +
                    (showBar
                        ? bottomBar + 12
                        : ReaderConfig.footerHeight + 8),
                child: LookingCard(
                  place: _placePage + 1,
                  atEnd: _currentPage == _pages.length - 1,
                  palette: p,
                  onBack: () => _jumpTo(_placePage),
                  onReadHere: _readUpToHere,
                ),
              ),

            if (_moved case final moved? when !looking)
              AnimatedPositioned(
                duration: ReaderConfig.barAnimation,
                curve: Curves.easeOutCubic,
                left: 12,
                right: 12,
                bottom: MediaQuery.of(context).padding.bottom +
                    (showBar
                        ? bottomBar + 12
                        : ReaderConfig.footerHeight + 8),
                child: MovedBar(
                  key: ObjectKey(moved),
                  page: moved.page + 1,
                  palette: p,
                  onUndo: _undoMove,
                  onGone: () {
                    _keepMove();
                    setState(() {});
                  },
                ),
              ),

            // the little ribbon in the corner of a bookmarked page
            if (bookmarked)
              Positioned(
                top: MediaQuery.of(context).padding.top + 4,
                right: 5,
                child: IgnorePointer(
                  child: Icon(
                    Icons.bookmark,
                    color: p.accent(context),
                    size: 22,
                  ),
                ),
              ),

            AnimatedBar(
              visible: showBar,
              fromTop: true,
              child: ReaderTopBar(
                title: widget.book.title,
                palette: p,
                bookmarked: bookmarked,
                // onBack: () => Navigator.pop(context),
                onBack: _exitReader,
                onBookmark: _pages.isEmpty ? null : _toggleBookmark,
                onSearch: _pages.isEmpty ? null : _openSearch,
                onSettings: _pages.isEmpty ? null : _openSettings,
                onChapters: _pages.isEmpty
                    ? null
                    : () {
                        _hideTimer?.cancel();
                        _scaffoldKey.currentState?.openEndDrawer();
                      },
              ),
            ),

            if (_pages.isNotEmpty)
              AnimatedBar(
                visible: showBar,
                fromTop: false,
                child: ReaderBottomBar(
                  palette: p,
                  currentPage: _currentPage,
                  totalPages: _pages.length,
                  onScrub: _jumpTo,
                  onScrubStart: _startScrub,
                  onScrubEnd: _endScrub,
                  friends: friends,
                  onPlaces: _showPlaces,
                  chat: chat
                      ? ChatButton(
                          palette: p,
                          unread: _saved ? 0 : _chatSeen.unread(_visibleThreads),
                          onTap: _openChat,
                        )
                      : null,
                ),
              ),

            // under the top bar while that is showing
            if (notice != null)
              AnimatedPositioned(
                duration: ReaderConfig.barAnimation,
                curve: Curves.easeOutCubic,
                top: showBar
                    ? topInset + ReaderConfig.topBarHeight + 8
                    : math.max(20, topInset + 8),
                left: 12,
                right: 12,
                child: ReplyNotice(
                  key: ValueKey(notice.reply.id),
                  reply: notice.reply,
                  page: _pageOf(notice.thread) + 1,
                  palette: p,
                  onView: () => _viewReply(notice.reply, notice.thread),
                  onGone: () => setState(() => _replies.remove(notice.reply)),
                ),
              ),

            // brightness: a black layer over everything, you can still tap through
            Positioned.fill(
              child: IgnorePointer(
                child: ColoredBox(
                  color: Colors.black.withOpacity(1 - _settings.brightness),
                ),
              ),
            ),
          ],
        ),
      )
    );
  }

  Widget _buildLoader(String label, ReaderPalette p) {
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          CircularProgressIndicator(color: p.accent(context)),
          const SizedBox(height: 14),
          Text(
            label,
            style: GoogleFonts.figtree(fontSize: 13, color: p.text),
          ),
        ],
      ),
    );
  }

  Widget _buildReader(ReaderPalette p) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final size = Size(constraints.maxWidth, constraints.maxHeight);

        if (_pagedSize != size && !_paginating) {
          WidgetsBinding.instance.addPostFrameCallback((_) => _paginate(size));
        }

        final controller = _pageController;
        if (_pages.isEmpty || controller == null) {
          return _buildLoader('Preparing pages…', p);
        }

        return Listener(
          // remembers where the finger went down, for taps that the
          // selectable text swallows
          onPointerDown: (e) => _lastDownX = e.position.dx,
          child: GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTapUp: (details) => _handleTap(details.globalPosition.dx),
            child: PageView.builder(
              key: ValueKey(_version),
              controller: controller,
              itemCount: _pages.length,
              onPageChanged: _onPageChanged,
              itemBuilder: (context, index) {
                final chapter = _finishedOn(index);
                final room = chapter == null ? 0.0 : _roomOn(index, chapter);
                final ending =
                    chapter != null && ChapterEnd.fits(context, room)
                        ? _chapterEnd(index, chapter)
                        : null;
                return AnimatedBuilder(
                  animation: controller,
                  builder: (context, child) {
                    // how far this page is from the centre (0 = in view)
                    double current = controller.initialPage.toDouble();
                    if (controller.hasClients &&
                        controller.position.haveDimensions) {
                      current = controller.page ?? current;
                    }
                    final double d =
                        (current - index).abs().clamp(0.0, 1.0).toDouble();

                    // the small transition: fade + shrink slightly while sliding
                    return Opacity(
                      opacity: 1 - d * 0.35,
                      child: Transform.scale(
                        scale: 1 - d * 0.05,
                        child: child,
                      ),
                    );
                  },
                  child: ReaderPageContent(
                    page: _pages[index],
                    settings: _settings,
                    highlights: _highlights,
                    // threads: _threads,
                    threads: _settings.comments == CommentView.show
                        ? [
                            for (final t in _visibleThreads)
                              if (!t.chatOnly) t,
                          ]
                        : const [],
                    onComment: _personal ? null : _commentOnSelection,
                    onTapThread: (t) => _showThread(thread: t),
                    searchHit: _searchHit,
                    onHighlight: _addHighlight,
                    onAddNote: _addHighlightWithNote,
                    onTapHighlight: _openHighlightSheet,
                    onTap: () => _handleTap(_lastDownX),
                    onSelectionActive: (active) => _selectionActive = active,
                    footer: ReaderFooter(
                      palette: p,
                      mode: _footerMode,
                      pageIndex: index,
                      pages: _pages,
                      onTap: _cycleFooter,
                      hint: chapter != null && ending == null
                          ? ChapterPill(
                              palette: p,
                              onTap: () => _openChapter(chapter),
                            )
                          : _commentHint(index, p),
                    ),
                    ending: ending,
                  ),
                );
              },
            ),
          ),
        );
      },
    );
  }
}

/// My place before I went back to an earlier day.
class _Moved {
  final int page; // where I went
  final int anchor;
  final double furthest;
  final DateTime? finishedAt;
  final bool finishedPending;
  Map<String, dynamic>? entry; // for the history, once it can't be undone

  _Moved({
    required this.page,
    required this.anchor,
    required this.furthest,
    required this.finishedAt,
    required this.finishedPending,
  });
}

class _HistoryPages implements HistoryPages {
  final _EpubReaderPageState _reader;
  _HistoryPages(this._reader);

  @override
  int get count => _reader._pages.length;

  @override
  int endingAt(double part) => _reader._pageAt(part);

  @override
  int startingAt(double part) => part <= 0
      ? 0
      : Paginator.pageForChar(
          _reader._pages, (part * _reader._totalChars).round() + 1);

  @override
  double partOf(int page) => _reader._progressOfPage(page);
}
