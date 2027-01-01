import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import 'package:deer_bookclub_app/widgets/avatars/user_avatar.dart';

import '../models/reader_settings.dart';
import '../reader_config.dart';

/// News about a friend that drops in from the top. The line at the bottom shows how long it stays; it waits while
/// something else (the comments, the settings...) is open on top.
class DropNotice extends StatefulWidget {
  final String? avatar;
  final String title;
  final String text;
  final ReaderPalette palette;
  final ({String label, VoidCallback onTap})? action;
  final VoidCallback onGone; // swiped away, or its time is up

  const DropNotice({
    super.key,
    required this.avatar,
    required this.title,
    required this.text,
    required this.palette,
    this.action,
    required this.onGone,
  });

  @override
  State<DropNotice> createState() => _DropNoticeState();
}

class _DropNoticeState extends State<DropNotice> with TickerProviderStateMixin {
  late final AnimationController _slide = AnimationController(
    vsync: this,
    duration: ReaderConfig.barAnimation,
  )..forward();
  late final AnimationController _time =
      AnimationController(vsync: this, duration: ReaderConfig.replyNoticeTime)
        ..addStatusListener((s) {
          if (s == AnimationStatus.completed) _leave();
        });

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final covered = ModalRoute.of(context)?.isCurrent == false;
    // with a screen reader on, it stays until it is dismissed
    if (covered || MediaQuery.accessibleNavigationOf(context)) {
      _time.stop();
    } else if (!_time.isCompleted) {
      _time.forward();
    }
  }

  @override
  void dispose() {
    _slide.dispose();
    _time.dispose();
    super.dispose();
  }

  Future<void> _leave() async {
    await _slide.reverse();
    if (mounted) widget.onGone();
  }

  @override
  Widget build(BuildContext context) {
    final p = widget.palette;
    final accent = p.accent(context);
    final dark = p.background.computeLuminance() < 0.2;
    final action = widget.action;
    // with large letters the button goes below, or no words fit beside it
    final large = MediaQuery.textScalerOf(context).scale(14) > 18;
    final view = action == null
        ? null
        : FilledButton(
            onPressed: action.onTap,
            style: FilledButton.styleFrom(
              backgroundColor: accent,
              foregroundColor: Colors.white,
              minimumSize: const Size(0, 44),
              padding: const EdgeInsets.symmetric(horizontal: 14),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
              textStyle: GoogleFonts.figtree(
                fontSize: 14,
                fontWeight: FontWeight.w600,
              ),
            ),
            child: Text(action.label),
          );

    return SlideTransition(
      position: Tween(
        begin: const Offset(0, -1.4),
        end: Offset.zero,
      ).animate(CurvedAnimation(parent: _slide, curve: Curves.easeOutCubic)),
      child: FadeTransition(
        opacity: _slide,
        child: Dismissible(
          key: const ValueKey('notice'),
          direction: DismissDirection.up,
          onDismissed: (_) => widget.onGone(),
          child: Semantics(
            liveRegion: true,
            container: true,
            child: Container(
              clipBehavior: Clip.antiAlias,
              decoration: BoxDecoration(
                // a step lighter than the page, or it gets lost in the dark
                color: dark ? Color.lerp(p.bar, p.text, 0.07) : p.bar,
                borderRadius: BorderRadius.circular(18),
                border: Border.all(color: p.track),
                boxShadow: const [
                  BoxShadow(
                    color: Colors.black38,
                    blurRadius: 24,
                    offset: Offset(0, 8),
                  ),
                ],
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Padding(
                    padding: const EdgeInsets.fromLTRB(14, 12, 12, 12),
                    child: Row(
                      children: [
                        UserAvatar(avatarUrl: widget.avatar, size: 40),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                widget.title,
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                                style: GoogleFonts.breeSerif(
                                  fontSize: 15,
                                  height: 1.3,
                                  color: p.text,
                                ),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                widget.text,
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                                style: GoogleFonts.figtree(
                                  fontSize: 13,
                                  height: 1.35,
                                  color: p.text.withOpacity(0.75),
                                ),
                              ),
                            ],
                          ),
                        ),
                        if (view != null && !large) ...[
                          const SizedBox(width: 12),
                          view,
                        ],
                      ],
                    ),
                  ),
                  if (view != null && large)
                    Padding(
                      padding: const EdgeInsets.fromLTRB(12, 0, 12, 12),
                      child: SizedBox(width: double.infinity, child: view),
                    ),
                  Container(
                    height: 3,
                    color: p.track,
                    alignment: Alignment.centerLeft,
                    child: AnimatedBuilder(
                      animation: _time,
                      builder: (_, __) => FractionallySizedBox(
                        widthFactor: 1 - _time.value,
                        heightFactor: 1,
                        child: ColoredBox(color: accent),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
