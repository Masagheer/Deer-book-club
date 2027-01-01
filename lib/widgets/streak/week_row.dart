import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:deer_bookclub_app/widgets/theme/app_colors.dart';

/// Sun to Sat, with a check on every day you read.
class StreakWeekRow extends StatelessWidget {
  final Set<String> days;
  final String today;
  final double circle;
  final bool animateToday;
  final Widget? todayCircle; // in place of today's own circle; calmer labels

  const StreakWeekRow({
    super.key,
    required this.days,
    required this.today,
    this.circle = 34,
    this.animateToday = false,
    this.todayCircle,
  });

  static const _labels = ['Sun', 'Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat'];

  String _ymd(DateTime d) =>
      '${d.year.toString().padLeft(4, '0')}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';

  @override
  Widget build(BuildContext context) {
    final t = DateTime.parse(today);
    final start = DateTime(t.year, t.month, t.day - (t.weekday % 7));

    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      crossAxisAlignment: todayCircle == null
          ? CrossAxisAlignment.center
          : CrossAxisAlignment.end,
      children: [
        for (int i = 0; i < 7; i++)
          _day(context, DateTime(start.year, start.month, start.day + i), i),
      ],
    );
  }

  Widget _day(BuildContext context, DateTime d, int i) {
    final key = _ymd(d);
    final done = days.contains(key);
    final isToday = key == today;
    final calm = todayCircle != null;

    Widget dot = Container(
      width: circle,
      height: circle,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: done ? context.colors.brand : context.colors.card,
        border: Border.all(
            color: !calm || done
                ? context.colors.accent
                : context.colors.pinkTintBorder,
            width: isToday && !done ? 2 : 1),
      ),
      child: done
          ? Icon(Icons.check_rounded, color: Colors.white, size: circle * .55)
          : null,
    );

    if (done && isToday && animateToday) {
      dot = TweenAnimationBuilder<double>(
        tween: Tween(begin: 0, end: 1),
        duration: const Duration(milliseconds: 900),
        curve: Curves.elasticOut,
        builder: (_, v, child) => Transform.scale(scale: v, child: child),
        child: dot,
      );
    }

    if (isToday && calm) dot = todayCircle!;

    final label = Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        dot,
        const SizedBox(height: 6),
        Text(
          _labels[i],
          style: GoogleFonts.figtree(
            fontSize: 11,
            fontWeight: calm && !isToday ? FontWeight.w500 : FontWeight.w700,
            color: isToday
                ? context.colors.accent
                : calm
                    ? context.colors.textHint
                    : context.colors.text,
          ),
        ),
      ],
    );
    return calm ? SizedBox(width: 38, child: label) : label;
  }
}