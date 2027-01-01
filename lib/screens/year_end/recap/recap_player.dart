import 'dart:async';
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:share_plus/share_plus.dart';

import 'package:deer_bookclub_app/models/year_end.dart';
import 'package:deer_bookclub_app/screens/year_end/recap/recap_look.dart';
import 'package:deer_bookclub_app/screens/year_end/recap/recap_slides.dart';
import 'package:deer_bookclub_app/screens/year_end/recap/recap_story.dart';
import 'package:deer_bookclub_app/services/share_origin.dart';
import 'package:deer_bookclub_app/services/year_end_live.dart';
import 'package:deer_bookclub_app/services/year_end_service.dart';
import 'package:deer_bookclub_app/widgets/layout/step_page.dart' show showNote;
import 'package:deer_bookclub_app/widgets/year_end/avatar_pile.dart';
import 'package:deer_bookclub_app/widgets/year_end/book_cover.dart';
import 'package:deer_bookclub_app/widgets/year_end/flip_book.dart';

/// The recap: a book of slides that turns its own pages. Tap the right side
/// to go on, the left side to go back, hold to pause. Shows who else is
/// watching, and everyone's reactions float up the screen.
class RecapPlayer extends StatefulWidget {
  final YearEndRound round;
  final bool live; // false for the sample
  final int start; // the slide to open on
  const RecapPlayer({
    super.key,
    required this.round,
    this.live = true,
    this.start = 0,
  });

  @override
  State<RecapPlayer> createState() => _RecapPlayerState();
}

class _RecapPlayerState extends State<RecapPlayer>
    with SingleTickerProviderStateMixin, WidgetsBindingObserver {
  late final List<RecapSlide> _slides = buildStory(widget.round);
  late final List<RecapLook> _looks = RecapLook.forStory(_slides);
  late final _clock = AnimationController(vsync: this)
    ..addStatusListener((s) {
      if (s == AnimationStatus.completed) _go(_page + 1);
    });
  final _book = FlipBookController();
  final _picture = GlobalKey();
  final _floating = <_Floating>[];
  YearEndLive? _live;
  StreamSubscription<String>? _reactions;
  late int _page = widget.start.clamp(0, _slides.length - 1);
  int _run = 0; // a new number starts every animation again
  bool _sharing = false;
  bool _loaded = false;

  bool get _last => _page == _slides.length - 1;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    if (widget.live) {
      _live = YearEndLive(widget.round, YearEndPlace.recap);
      _reactions = _live!.reactions.listen(_float);
    }
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_loaded) return;
    _loaded = true;
    // so no cover pops in halfway through its reveal
    for (final b in widget.round.books) {
      final image = BookCover.image(b);
      if (image != null) precacheImage(image, context, onError: (_, __) {});
    }
    _start();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) =>
      state == AppLifecycleState.resumed ? _resume() : _clock.stop();

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _hangUp();
    _clock.dispose();
    super.dispose();
  }

  /// As soon as they leave, because the lobby under this page joins the same
  /// channel again.
  void _hangUp() {
    _reactions?.cancel();
    _live?.dispose();
    _reactions = null;
    _live = null;
  }

  Duration get _time => Duration(
    seconds: switch (_slides[_page]) {
      BookSlide() || GuessSlide() || OutcomeSlide() || CommentSlide() => 9,
      ShelfSlide() || VersusSlide() || GenreSlide() || PeopleSlide() => 8,
      _ => 7,
    },
  );

  void _start() {
    _clock.duration = _time;
    _clock.value = 0;
    _resume();
  }

  /// The last slide stays, and nothing moves by itself for screen readers.
  void _resume() {
    if (_last) {
      _clock.stop();
      _clock.value = 0.999;
    } else if (!MediaQuery.accessibleNavigationOf(context)) {
      _clock.forward();
    }
  }

  void _go(int page) {
    if (page < 0 || page >= _slides.length) return;
    _book.turnTo(page);
  }

  void _again() {
    setState(() => _run++);
    _go(0);
  }

  void _react(String emoji) {
    HapticFeedback.selectionClick();
    _float(emoji);
    _live?.react(emoji);
  }

  void _float(String emoji) {
    if (!mounted || _floating.length > 40) return;
    setState(() => _floating.add(_Floating(emoji)));
  }

  /// Shares the last slide as a picture.
  Future<void> _share() async {
    if (_sharing) return;
    setState(() => _sharing = true);
    try {
      final box =
          _picture.currentContext!.findRenderObject() as RenderRepaintBoundary;
      final origin = shareOrigin(context);
      final image = await box.toImage(pixelRatio: 3);
      final bytes = await image.toByteData(format: ui.ImageByteFormat.png);
      image.dispose();
      await Share.shareXFiles(
        [XFile.fromData(bytes!.buffer.asUint8List(), mimeType: 'image/png')],
        fileNameOverrides: ['our-${widget.round.year}-in-books.png'],
        sharePositionOrigin: origin,
      );
    } catch (e) {
      debugPrint('SHARE RECAP ERROR: $e');
      if (mounted) showNote(context, 'Could not share the picture.');
    } finally {
      if (mounted) setState(() => _sharing = false);
    }
  }

  // ───────────── on top of the slides ─────────────

  Widget _bars(Color ink) => AnimatedBuilder(
    animation: _clock,
    builder: (_, __) => Row(
      children: [
        for (var i = 0; i < _slides.length; i++)
          Expanded(
            child: Container(
              height: 3,
              margin: const EdgeInsets.symmetric(horizontal: 1),
              alignment: Alignment.centerLeft,
              decoration: BoxDecoration(
                color: ink.withValues(alpha: 0.28),
                borderRadius: BorderRadius.circular(2),
              ),
              child: FractionallySizedBox(
                widthFactor: i < _page
                    ? 1
                    : i == _page
                    ? _clock.value
                    : 0,
                child: Container(
                  decoration: BoxDecoration(
                    color: ink,
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),
            ),
          ),
      ],
    ),
  );

  Widget _watching(Color ink) {
    final live = _live;
    if (live == null) {
      if (widget.live) return const SizedBox.shrink(); // on the way out
      return Text(
        'Sample recap',
        style: GoogleFonts.figtree(fontSize: 13, color: ink),
      );
    }
    return ValueListenableBuilder(
      valueListenable: live.others,
      builder: (_, others, __) => Row(
        children: [
          if (others.isNotEmpty) ...[
            AvatarPile(others, size: 28, max: 4),
            const SizedBox(width: 8),
            Flexible(
              child: Text(
                others.length == 1
                    ? '${others.first.name} is watching too'
                    : '${others.length + 1} watching together',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: GoogleFonts.figtree(
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  color: ink,
                ),
              ),
            ),
          ] else
            Text(
              widget.round.clubName,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: GoogleFonts.figtree(
                fontSize: 13,
                fontWeight: FontWeight.w600,
                color: ink,
              ),
            ),
        ],
      ),
    );
  }

  Widget _pill(String label, IconData icon, VoidCallback onTap) => Expanded(
    child: Material(
      color: Colors.white,
      borderRadius: BorderRadius.circular(10),
      child: InkWell(
        borderRadius: BorderRadius.circular(10),
        onTap: onTap,
        child: SizedBox(
          height: 48,
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(icon, size: 18, color: RecapLook.pink.paper),
              const SizedBox(width: 8),
              Flexible(
                child: Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: GoogleFonts.figtree(
                    fontSize: 15,
                    fontWeight: FontWeight.w600,
                    color: RecapLook.pink.paper,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    ),
  );

  Widget _bottom() => _last
      ? Row(
          children: [
            _pill('Watch again', Icons.replay_rounded, _again),
            const SizedBox(width: 12),
            _pill('Share', Icons.ios_share_rounded, _share),
          ],
        )
      : Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            for (final e in yearEndReactions)
              Semantics(
                button: true,
                label: 'React with $e',
                child: GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onTap: () => _react(e),
                  child: SizedBox(
                    width: 52,
                    height: 48,
                    child: Center(
                      child: Text(e, style: const TextStyle(fontSize: 25)),
                    ),
                  ),
                ),
              ),
          ],
        );

  @override
  Widget build(BuildContext context) {
    final look = _looks[_page];
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: look.dark ? SystemUiOverlayStyle.light : SystemUiOverlayStyle.dark,
      child: PopScope(
        onPopInvokedWithResult: (popped, _) {
          if (popped) _hangUp();
        },
        child: Scaffold(
          backgroundColor: look.paper,
          body: Stack(
            children: [
              Positioned.fill(
                child: GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onTapUp: (d) {
                    final left =
                        d.localPosition.dx <
                        MediaQuery.sizeOf(context).width / 3;
                    _go(left ? _page - 1 : _page + 1);
                  },
                  onLongPressStart: (_) => _clock.stop(),
                  onLongPressEnd: (_) => _resume(),
                  onLongPressCancel: _resume,
                  child: FlipBook(
                    key: ValueKey(_run),
                    controller: _book,
                    count: _slides.length,
                    initialPage: _page,
                    paper: (i) => _looks[i].shape,
                    onPageChanged: (p) {
                      setState(() => _page = p);
                      _start();
                      if (widget.live) {
                        YearEndService.savePlace(widget.round, p);
                      }
                    },
                    itemBuilder: (_, i) {
                      final view = RecapSlideView(
                        slide: _slides[i],
                        look: _looks[i],
                        index: i,
                        onGuessed: () {
                          if (_page == i) _go(i + 1);
                        },
                      );
                      return i == _slides.length - 1
                          ? RepaintBoundary(key: _picture, child: view)
                          : view;
                    },
                  ),
                ),
              ),
              for (final f in _floating)
                _FloatingEmoji(
                  key: ObjectKey(f),
                  f,
                  onDone: () => setState(() => _floating.remove(f)),
                ),
              Positioned(
                top: 0,
                left: 14,
                right: 6,
                child: SafeArea(
                  child: Column(
                    children: [
                      const SizedBox(height: 10),
                      Padding(
                        padding: const EdgeInsets.only(right: 8),
                        child: _bars(look.ink),
                      ),
                      Row(
                        children: [
                          Expanded(child: _watching(look.ink)),
                          IconButton(
                            tooltip: 'Close',
                            icon: Icon(Icons.close_rounded, color: look.ink),
                            onPressed: () => Navigator.maybePop(context),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
              Positioned(
                left: 24,
                right: 24,
                bottom: 0,
                child: SafeArea(
                  child: Padding(
                    padding: const EdgeInsets.only(bottom: 14),
                    child: _bottom(),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _Floating {
  final String emoji;
  final double x = math.Random().nextDouble();
  final double sway = math.Random().nextDouble() * 6.28;
  _Floating(this.emoji);
}

class _FloatingEmoji extends StatelessWidget {
  final _Floating item;
  final VoidCallback onDone;
  const _FloatingEmoji(this.item, {super.key, required this.onDone});

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.sizeOf(context);
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: 1),
      duration: const Duration(milliseconds: 2600),
      onEnd: onDone,
      builder: (_, t, child) => Positioned(
        left:
            size.width * (0.12 + item.x * 0.68) +
            math.sin(item.sway + t * 7) * 14,
        bottom: 70 + size.height * 0.55 * Curves.easeOut.transform(t),
        child: IgnorePointer(
          child: Opacity(
            opacity: ((1 - t) * 2.5).clamp(0.0, 1.0),
            child: Transform.scale(
              scale: Curves.easeOutBack.transform((t * 5).clamp(0.0, 1.0)),
              child: child,
            ),
          ),
        ),
      ),
      child: Text(item.emoji, style: const TextStyle(fontSize: 38)),
    );
  }
}
