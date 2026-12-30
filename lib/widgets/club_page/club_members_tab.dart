import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import 'package:deer_bookclub_app/models/club_member.dart';
import 'package:deer_bookclub_app/services/format_date.dart';
import 'package:deer_bookclub_app/services/open_profile.dart';
import 'package:deer_bookclub_app/widgets/avatars/user_avatar.dart';
import 'package:deer_bookclub_app/widgets/club_page/club_section.dart';
import 'package:deer_bookclub_app/widgets/theme/brand_colors.dart';

/// One member. The whole row opens their profile.
class ClubMemberRow extends StatelessWidget {
  final ClubMember member;
  final bool isMe;

  /// How far they are in the current book. Null shows when they joined.
  final double? progress;
  const ClubMemberRow(
      {super.key, required this.member, required this.isMe, this.progress});

  Widget _tag(String text) => Container(
        margin: const EdgeInsets.only(left: 8),
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
        decoration: BoxDecoration(
          color: kPinkTint,
          borderRadius: BorderRadius.circular(999),
        ),
        child: Text(text,
            style: GoogleFonts.figtree(
                fontSize: 11.5,
                fontWeight: FontWeight.w600,
                color: kBrandDark)),
      );

  @override
  Widget build(BuildContext context) {
    final p = progress;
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
                      if (p == null && member.role != 'member')
                        _tag(member.isOwner ? 'Owner' : 'Admin'),
                    ],
                  ),
                  if (p == null)
                    Text('Joined ${formatDate(member.joinedAt)}',
                        style: GoogleFonts.figtree(
                            fontSize: 13, color: kHintGrey))
                  else ...[
                    const SizedBox(height: 7),
                    ReadingBar(p),
                  ],
                ],
              ),
            ),
            const SizedBox(width: 12),
            if (p == null)
              const Icon(Icons.chevron_right_rounded, color: kInkLine)
            else
              SizedBox(
                width: 40,
                child: Text('${(p * 100).round()}%',
                    textAlign: TextAlign.end,
                    style: GoogleFonts.figtree(
                        fontSize: 13, fontWeight: FontWeight.w600)),
              ),
          ],
        ),
      ),
    );
  }
}

class ReadingBar extends StatelessWidget {
  final double value; // 0 to 1
  final Color track;
  const ReadingBar(this.value, {super.key, this.track = kSoftGrey});

  @override
  Widget build(BuildContext context) => ClipRRect(
        borderRadius: BorderRadius.circular(999),
        child: LinearProgressIndicator(
          value: value,
          minHeight: 6,
          backgroundColor: track,
          valueColor: const AlwaysStoppedAnimation(kBrandPink),
        ),
      );
}
