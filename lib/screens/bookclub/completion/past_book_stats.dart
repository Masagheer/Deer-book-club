import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import 'package:deer_bookclub_app/widgets/avatars/user_avatar.dart';
import 'package:deer_bookclub_app/widgets/tiles/stat_item.dart';

import 'book_completion_service.dart';
import 'package:deer_bookclub_app/widgets/theme/app_colors.dart';

/// How the club did on one book: who finished, how long it took, who was first.
class PastBookStats extends StatelessWidget {
  final BookSummary summary;
  const PastBookStats(this.summary, {super.key});

  Widget _reader(BuildContext context, String label, MemberResult r) {
    final time = r.readingTime;
    return Expanded(
      child: Row(
        children: [
          CircleAvatar(radius: 16, backgroundImage: avatarProvider(r.avatar)),
          const SizedBox(width: 8),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  style: GoogleFonts.figtree(
                    fontSize: 11,
                    color: context.colors.textFaint,
                  ),
                ),
                Text(
                  r.name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: GoogleFonts.breeSerif(fontSize: 13),
                ),
                if (time != null)
                  Text(
                    BookSummary.days(time),
                    style: GoogleFonts.figtree(fontSize: 12),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final s = summary;
    if (s.members == 0) return const SizedBox.shrink();
    return Column(
      children: [
        Wrap(
          alignment: WrapAlignment.center,
          spacing: 22,
          runSpacing: 12,
          children: [
            for (final (number, label) in [
              ('${s.finished} of ${s.members}', 'Finished'),
              ('${s.dnf}', 'DNF'),
              if (s.unfinished > 0) ('${s.unfinished}', 'Stopped'),
              if (s.average != null)
                (BookSummary.days(s.average!), 'Average time'),
            ])
              IntrinsicWidth(
                child: StatItem(number: number, label: label),
              ),
          ],
        ),
        if (s.first != null && s.last != null) ...[
          const SizedBox(height: 18),
          Row(
            children: [
              _reader(context, 'First to finish', s.first!),
              const SizedBox(width: 12),
              _reader(context, 'Last to finish', s.last!),
            ],
          ),
        ],
      ],
    );
  }
}
