import 'package:flutter/material.dart';

// import 'package:deer_bookclub_app/services/ad_gate.dart';
import 'package:deer_bookclub_app/services/streak_service.dart';

import 'streak_page.dart';

class StreakFlow {
  /// Call when leaving the reader. Shows the ad then the streak page, but
  /// only for the first reading of each day.
  static Future<void> afterReading(BuildContext context) async {
    final s = await StreakService.fetch();
    if (s == null || !s.readToday) return;
    if (await StreakService.alreadyCelebrated(s.today)) return;
    await StreakService.markCelebrated(s.today);

    // if (!context.mounted) return;
    // try {
    //   await AdGate.show(context);
    // } catch (_) {} // a broken ad never blocks the streak page

    if (!context.mounted) return;
    await Navigator.push(
      context,
      MaterialPageRoute(
        fullscreenDialog: true,
        builder: (_) => StreakPage(summary: s, celebrate: true),
      ),
    );
  }
}