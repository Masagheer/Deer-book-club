import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import 'package:deer_bookclub_app/models/book_progress.dart';
import 'package:deer_bookclub_app/models/club_member.dart';
import 'package:deer_bookclub_app/services/format_date.dart';
import 'package:deer_bookclub_app/services/open_profile.dart';
import 'package:deer_bookclub_app/widgets/avatars/user_avatar.dart';
import 'package:deer_bookclub_app/widgets/club_page/club_section.dart';
import 'package:deer_bookclub_app/widgets/theme/brand_colors.dart';
import 'package:deer_bookclub_app/widgets/theme/app_colors.dart';

/// One member. The whole row opens their profile.
class ClubMemberRow extends StatelessWidget {
  final ClubMember member;
  final bool isMe;

  /// Where they are in the current book. Null shows when they joined.
  final BookProgress? reading;
  const ClubMemberRow(
      {super.key, required this.member, required this.isMe, this.reading});

  Widget _tag(BuildContext context, String text) => Container(
        margin: const EdgeInsets.only(left: 8),
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
        decoration: BoxDecoration(
          color: context.colors.pinkTint,
          borderRadius: BorderRadius.circular(999),
        ),
        child: Text(text,
            style: GoogleFonts.figtree(
                fontSize: 11.5,
                fontWeight: FontWeight.w600,
                color: context.colors.accentDeep)),
      );

  @override
  Widget build(BuildContext context) {
    final r = reading;
    final note = GoogleFonts.figtree(fontSize: 13, color: context.colors.textHint);
    return InkWell(
      onTap: () => openProfile(context, member.userId),
      child: Padding(
        padding:
            const EdgeInsets.symmetric(horizontal: kClubSide, vertical: 10),
        child: Row(
          children: [
            UserAvatar(avatarUrl: member.avatarUrl, size: 46),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Flexible(
                        child: Text(
                            isMe ? '${member.username} (you)' : member.username,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: GoogleFonts.breeSerif(fontSize: 15.5)),
                      ),
                      if (r == null && member.role != 'member')
                        _tag(context, member.isOwner ? 'Owner' : 'Admin'),
                    ],
                  ),
                  if (r == null)
                    Text('Joined ${formatDate(member.joinedAt)}', style: note)
                  else
                    switch (r.status) {
                      ReadingStatus.finished => Text(
                          'Finished ${formatDate(r.finishedAt!.toIso8601String())}',
                          style: note),
                      ReadingStatus.reading => Padding(
                          padding: const EdgeInsets.only(top: 7, bottom: 5),
                          child: ReadingBar(r.value),
                        ),
                      ReadingStatus.notStarted =>
                        Text('Hasn\'t started yet', style: note),
                      ReadingStatus.dnf =>
                        Text('Doesn\'t want to read this one', style: note),
                    },
                ],
              ),
            ),
            const SizedBox(width: 12),
            if (r == null)
              Icon(Icons.chevron_right_rounded, color: context.colors.inkLine)
            else
              switch (r.status) {
                ReadingStatus.finished => Icon(Icons.check_circle_rounded,
                    size: 21, color: context.colors.success),
                ReadingStatus.reading => Text('${(r.value * 100).round()}%',
                    style: GoogleFonts.figtree(
                        fontSize: 13, fontWeight: FontWeight.w600)),
                ReadingStatus.notStarted => const SizedBox.shrink(),
                ReadingStatus.dnf => _tag(context, 'DNF'),
              },
          ],
        ),
      ),
    );
  }
}

class ReadingBar extends StatelessWidget {
  final double value; // 0 to 1
  const ReadingBar(this.value, {super.key});

  @override
  Widget build(BuildContext context) => ClipRRect(
        borderRadius: BorderRadius.circular(999),
        child: LinearProgressIndicator(
          value: value,
          minHeight: 6,
          backgroundColor: context.colors.softFill,
          valueColor: const AlwaysStoppedAnimation(kBrandPink),
        ),
      );
}
