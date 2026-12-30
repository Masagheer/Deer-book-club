import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import 'package:deer_bookclub_app/screens/streak/streak_page.dart';
import 'package:deer_bookclub_app/services/reading_time_service.dart';
import 'package:deer_bookclub_app/services/streak_service.dart';
import 'package:deer_bookclub_app/widgets/streak/animated_flame.dart';
import 'package:deer_bookclub_app/widgets/streak/week_row.dart';
import 'package:deer_bookclub_app/widgets/theme/app_colors.dart';

class StreakCard extends StatefulWidget {
  const StreakCard({super.key});

  @override
  State<StreakCard> createState() => _StreakCardState();
}

class _StreakCardState extends State<StreakCard> {
  static const pink = Color(0xFFE74265);

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    if (StreakService.latest.value == null) {
      final c = await StreakService.cached();
      if (c != null && StreakService.latest.value == null && mounted) {
        StreakService.latest.value = c;
      }
    }
    StreakService.syncTimezone();
    StreakService.fetch();
    ReadingTimeService.flush(); // reading done while offline
  }

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<StreakSummary?>(
      valueListenable: StreakService.latest,
      builder: (context, s, _) {
        final today = s?.today ?? DateTime.now().toIso8601String().substring(0, 10);
        final current = s?.current ?? 0;
        final readToday = s?.readToday ?? false;

        String subtitle;
        if (s == null || current == 0) {
          subtitle = 'Read a page to start a streak';
        } else if (!readToday) {
          subtitle = 'Read today to keep your $current-day streak';
        } else {
          subtitle = current == 1 ? '1 day' : '$current days';
        }

        return GestureDetector(
          onTap: s == null
              ? null
              : () => Navigator.push(
                    context,
                    MaterialPageRoute(builder: (_) => StreakPage(summary: s)),
                  ),
          child: Container(
            width: double.infinity,
            padding: const EdgeInsets.fromLTRB(18, 16, 18, 14),
            decoration: BoxDecoration(
              color: context.colors.card,
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: context.colors.pinkTintBorder),
              boxShadow: [
                BoxShadow(
                  color: pink.withOpacity(0.08),
                  blurRadius: 18,
                  offset: const Offset(0, 6),
                ),
              ],
            ),
            child: Column(
              children: [
                Row(
                  children: [
                    AnimatedFlame(size: 46, lit: readToday),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text('Streak',
                              style: GoogleFonts.breeSerif(fontSize: 15)),
                          const SizedBox(height: 2),
                          Text(
                            subtitle,
                            style: GoogleFonts.figtree(
                              fontSize: 12,
                              color: !readToday && current > 0
                                  ? context.colors.accent
                                  : context.colors.textFaint,
                            ),
                          ),
                        ],
                      ),
                    ),
                    Icon(Icons.chevron_right_rounded,
                        color: context.colors.textFaint),
                  ],
                ),
                const SizedBox(height: 14),
                StreakWeekRow(
                  days: s?.days ?? const {},
                  today: today,
                  circle: 28,
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}