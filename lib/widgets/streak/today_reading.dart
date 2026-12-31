import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import 'package:deer_bookclub_app/services/reading_time_service.dart';
import 'package:deer_bookclub_app/widgets/theme/app_colors.dart';

/// "Today's Reading": the minutes read today on an arc that fills up to the
/// daily goal. Tap it to change the goal.
class TodayReading extends StatefulWidget {
  const TodayReading({super.key});

  @override
  State<TodayReading> createState() => _TodayReadingState();
}

class _TodayReadingState extends State<TodayReading> {
  Duration? _read;
  int _goal = ReadingTimeService.goals.first;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final goal = await ReadingTimeService.goalMinutes();
    if (mounted) setState(() => _goal = goal);
    final read = await ReadingTimeService.today();
    if (mounted) setState(() => _read = read);
  }

  Future<void> _changeGoal() async {
    final picked = await showModalBottomSheet<int>(
      context: context,
      showDragHandle: true,
      isScrollControlled: true,
      builder: (sheet) => SafeArea(
        left: false,
        right: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(24, 0, 24, 24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                'Daily reading goal',
                style: GoogleFonts.breeSerif(fontSize: 22, color: context.colors.ink),
              ),
              const SizedBox(height: 16),
              Wrap(
                spacing: 10,
                runSpacing: 10,
                alignment: WrapAlignment.center,
                children: [
                  for (final m in ReadingTimeService.goals)
                    ChoiceChip(
                      label: Text(
                        '$m min',
                        style: GoogleFonts.figtree(
                          fontWeight: FontWeight.w600,
                          color: m == _goal ? Colors.white : context.colors.accent,
                        ),
                      ),
                      selected: m == _goal,
                      showCheckmark: false,
                      selectedColor: context.colors.brand,
                      backgroundColor: context.colors.card,
                      side: BorderSide(color: context.colors.accent),
                      onSelected: (_) => Navigator.pop(sheet, m),
                    ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
    if (picked == null) return;
    await ReadingTimeService.setGoal(picked);
    if (mounted) setState(() => _goal = picked);
  }

  /// 4:05, or 1:04:05 after an hour.
  static String _time(Duration d) {
    String two(int v) => v.toString().padLeft(2, '0');
    final m = d.inMinutes % 60, s = two(d.inSeconds % 60);
    return d.inHours > 0 ? '${d.inHours}:${two(m)}:$s' : '$m:$s';
  }

  @override
  Widget build(BuildContext context) {
    final read = _read;
    final part = read == null
        ? 0.0
        : (read.inSeconds / (_goal * 60)).clamp(0.0, 1.0).toDouble();
    return Semantics(
      button: true,
      label: 'Change your daily reading goal',
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: _changeGoal,
        child: SizedBox(
          width: 250,
          height: 150,
          child: TweenAnimationBuilder<double>(
            tween: Tween(begin: 0, end: part),
            duration: const Duration(milliseconds: 1100),
            curve: Curves.easeOutCubic,
            builder: (_, v, child) =>
                CustomPaint(painter: _ArcPainter(v, context.colors.pinkTintBorder, context.colors.brand), child: child),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.end,
              children: [
                Text(
                  'Today\'s reading',
                  style: GoogleFonts.breeSerif(fontSize: 15, color: context.colors.ink),
                ),
                Text(
                  read == null ? '-:--' : _time(read),
                  style: GoogleFonts.breeSerif(
                    fontSize: 44,
                    height: 1.15,
                    color: context.colors.ink,
                  ),
                ),
                Text(
                  part >= 1
                      ? 'You hit your $_goal-minute goal!'
                      : 'of your $_goal-minute goal',
                  style: GoogleFonts.figtree(fontSize: 13, color: context.colors.inkSoft),
                ),
                const SizedBox(height: 6),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _ArcPainter extends CustomPainter {
  final double part;
  final Color track;
  final Color color;
  _ArcPainter(this.part, this.track, this.color);

  @override
  void paint(Canvas canvas, Size size) {
    final box = Rect.fromCircle(
      center: Offset(size.width / 2, size.height - 12),
      radius: size.width / 2 - 8,
    );
    final line = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 9
      ..strokeCap = StrokeCap.round
      ..color = track;
    canvas.drawArc(box, math.pi, math.pi, false, line);
    if (part > 0) {
      canvas.drawArc(
        box,
        math.pi,
        math.pi * part,
        false,
        line..color = color,
      );
    }
  }

  @override
  bool shouldRepaint(_ArcPainter old) => 
      old.part != part || old.track != track || old.color != color;
}
