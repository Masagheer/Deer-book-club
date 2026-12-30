import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import 'package:deer_bookclub_app/screens/streak/streak_page.dart';
import 'package:deer_bookclub_app/services/streak_service.dart';

import 'acorn_icon.dart';
import 'package:deer_bookclub_app/widgets/theme/app_colors.dart';

class AcornsTile extends StatefulWidget {
  const AcornsTile({super.key});

  @override
  State<AcornsTile> createState() => _AcornsTileState();
}

class _AcornsTileState extends State<AcornsTile> {
  @override
  void initState() {
    super.initState();
    () async {
      if (StreakService.latest.value == null) {
        final c = await StreakService.cached();
        if (c != null && StreakService.latest.value == null) {
          StreakService.latest.value = c;
        }
      }
      StreakService.fetch();
    }();
  }

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<StreakSummary?>(
      valueListenable: StreakService.latest,
      builder: (context, s, _) {
        return InkWell(
          onTap: s == null
              ? null
              : () => Navigator.push(
                    context,
                    MaterialPageRoute(builder: (_) => StreakPage(summary: s)),
                  ),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 30, vertical: 16),
            child: Row(
              children: [
                const AcornIcon(size: 24),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('Acorns', style: GoogleFonts.breeSerif(fontSize: 14)),
                      const SizedBox(height: 2),
                      Text(
                        s == null
                            ? 'Read daily to earn acorns for your bookclub'
                            : 'Streak ${s.current}  •  Longest ${s.longest}',
                        style: GoogleFonts.figtree(
                            fontSize: 12, color: context.colors.textFaint),
                      ),
                    ],
                  ),
                ),
                Text('${s?.acorns ?? 0}',
                    style: GoogleFonts.breeSerif(
                        fontSize: 20, color: context.colors.accent)),
              ],
            ),
          ),
        );
      },
    );
  }
}