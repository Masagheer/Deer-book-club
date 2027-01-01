import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import 'package:deer_bookclub_app/screens/streak/streak_page.dart';
import 'package:deer_bookclub_app/services/reading_time_service.dart';
import 'package:deer_bookclub_app/services/streak_service.dart';
import 'package:deer_bookclub_app/widgets/streak/animated_flame.dart';
import 'package:deer_bookclub_app/widgets/streak/week_row.dart';
import 'package:deer_bookclub_app/widgets/theme/app_colors.dart';

/// The streak and this week, straight on the page. Today's circle fills up
/// with the minutes read, until the daily goal.
class HomeStreak extends StatefulWidget {
  final int visit; // goes up when the minutes may have changed
  const HomeStreak({super.key, this.visit = 0});

  @override
  State<HomeStreak> createState() => _HomeStreakState();
}

class _HomeStreakState extends State<HomeStreak> {
  Duration? _read; // null = not known (yet)
  int _goal = ReadingTimeService.goals.first;

  @override
  void initState() {
    super.initState();
    _start();
  }

  @override
  void didUpdateWidget(HomeStreak old) {
    super.didUpdateWidget(old);
    if (old.visit != widget.visit) _load();
  }

  Future<void> _start() async {
    _load();
    if (StreakService.latest.value == null) {
      final c = await StreakService.cached();
      if (c != null && StreakService.latest.value == null && mounted) {
        StreakService.latest.value = c;
      }
    }
    StreakService.syncTimezone();
  }

  Future<void> _load() async {
    StreakService.fetch();
    final goal = await ReadingTimeService.goalMinutes();
    if (mounted) setState(() => _goal = goal);
    // also sends the reading done while offline
    final read = await ReadingTimeService.today();
    if (mounted && read != null) setState(() => _read = read);
  }

  Future<void> _open(StreakSummary s) async {
    await Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => StreakPage(summary: s)),
    );
    if (mounted) _load(); // the goal is changed there
  }

  String _line(int current, bool readToday) {
    final read = _read;
    final left = _goal - (read?.inSeconds ?? 0) / 60;
    if (read != null && left <= 0) return 'You reached today\'s goal';
    if (!readToday && (read?.inMinutes ?? 0) == 0) {
      return current == 0
          ? 'Read a page to start a streak'
          : 'Read today to keep your streak';
    }
    if (read == null) return 'You read today';
    final n = left.ceil();
    return '$n more ${n == 1 ? 'minute' : 'minutes'} to reach today\'s goal';
  }

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<StreakSummary?>(
      valueListenable: StreakService.latest,
      builder: (context, s, _) {
        final current = s?.current ?? 0;
        final readToday = s?.readToday ?? false;
        return Semantics(
          button: s != null,
          child: GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: s == null ? null : () => _open(s),
            child: Column(
              children: [
                Row(
                  children: [
                    AnimatedFlame(size: 45, lit: readToday),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text('$current day streak',
                              style: GoogleFonts.breeSerif(
                                  fontSize: 22,
                                  height: 1.15,
                                  color: context.colors.text)),
                          const SizedBox(height: 2),
                          Text(_line(current, readToday),
                              style: GoogleFonts.figtree(
                                  fontSize: 13.5,
                                  color: context.colors.textHint)),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 18),
                StreakWeekRow(
                  days: s?.days ?? const {},
                  today: s?.today ?? ymd(DateTime.now()),
                  circle: 24,
                  todayCircle: _TodayRing(
                      read: _read, goal: _goal, readToday: readToday),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}

class _TodayRing extends StatelessWidget {
  final Duration? read;
  final int goal;
  final bool readToday;
  const _TodayRing(
      {required this.read, required this.goal, required this.readToday});

  @override
  Widget build(BuildContext context) {
    final read = this.read;
    final part = read == null
        ? 0.0
        : (read.inSeconds / (goal * 60)).clamp(0.0, 1.0).toDouble();
    return Semantics(
      label: read == null
          ? null
          : '${read.inMinutes} of $goal minutes read today',
      excludeSemantics: true,
      child: TweenAnimationBuilder<double>(
        tween: Tween(begin: 0, end: part),
        duration: const Duration(milliseconds: 900),
        curve: Curves.easeOutCubic,
        builder: (_, v, child) => CustomPaint(
          painter:
              _RingPainter(v, context.colors.pinkTintBorder, context.colors.brand),
          child: child,
        ),
        child: SizedBox.square(
          dimension: 38,
          child: Padding(
            padding: const EdgeInsets.all(7),
            child: FittedBox(
              fit: BoxFit.scaleDown,
              child: read != null
                  ? Text('${read.inMinutes}',
                      textScaler: TextScaler.noScaling,
                      style: GoogleFonts.breeSerif(
                          fontSize: 14.5, color: context.colors.text))
                  : readToday // offline: that much is known
                      ? Icon(Icons.check_rounded,
                          size: 18, color: context.colors.accent)
                      : const SizedBox.shrink(),
            ),
          ),
        ),
      ),
    );
  }
}

class _RingPainter extends CustomPainter {
  final double part;
  final Color track;
  final Color color;
  const _RingPainter(this.part, this.track, this.color);

  @override
  void paint(Canvas canvas, Size size) {
    final box = (Offset.zero & size).deflate(2);
    final line = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3.5
      ..strokeCap = StrokeCap.round
      ..color = track;
    canvas.drawOval(box, line);
    if (part > 0) {
      canvas.drawArc(
          box, -math.pi / 2, math.pi * 2 * part, false, line..color = color);
    }
  }

  @override
  bool shouldRepaint(_RingPainter old) =>
      old.part != part || old.track != track || old.color != color;
}
