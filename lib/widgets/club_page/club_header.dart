import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:google_fonts/google_fonts.dart';

import 'package:deer_bookclub_app/widgets/avatars/club_avatar.dart';
import 'package:deer_bookclub_app/widgets/avatars/user_avatar.dart';
import 'package:deer_bookclub_app/widgets/club_page/club_section.dart';
import 'package:deer_bookclub_app/widgets/profile/profile_parts.dart';

/// Picture, name, owner, numbers, buttons and tagline. The same shape as a
/// person's profile.
class ClubHeader extends StatelessWidget {
  final String name;
  final String? bio;
  final String? imageUrl;
  final String? ownerName;
  final String? ownerAvatar;
  final VoidCallback onOwner;
  final int completed;
  final int members;
  final int acorns;
  final VoidCallback onMembers;

  /// [ProfilePill]s, side by side.
  final List<Widget> buttons;

  const ClubHeader({
    super.key,
    required this.name,
    required this.bio,
    required this.imageUrl,
    required this.ownerName,
    required this.ownerAvatar,
    required this.onOwner,
    required this.completed,
    required this.members,
    required this.acorns,
    required this.onMembers,
    required this.buttons,
  });

  Widget _owner() => GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onOwner,
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 6),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              UserAvatar(avatarUrl: ownerAvatar, size: 22),
              const SizedBox(width: 7),
              Flexible(
                child: Text(ownerName ?? 'Unknown',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: GoogleFonts.figtree(fontSize: 14)),
              ),
              const SizedBox(width: 5),
              SvgPicture.asset('assets/svgs/badge.svg', width: 12),
            ],
          ),
        ),
      );

  @override
  Widget build(BuildContext context) {
    final tagline = (bio ?? '').trim();
    return Padding(
      padding: const EdgeInsets.fromLTRB(kClubSide, 14, kClubSide, 14),
      child: Column(
        children: [
          Container(
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.10),
                  blurRadius: 12,
                  offset: const Offset(0, 4),
                ),
              ],
            ),
            child: ClubAvatar(imageUrl: imageUrl, size: 96),
          ),
          const SizedBox(height: 12),
          Text(name,
              textAlign: TextAlign.center,
              style: GoogleFonts.breeSerif(fontSize: 21, height: 1.15)),
          _owner(),
          const SizedBox(height: 8),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              ProfileStat('$completed', 'Completed'),
              const ProfileStatDivider(),
              ProfileStat('$members', 'Members', onTap: onMembers),
              const ProfileStatDivider(),
              ProfileStat('$acorns', 'Acorns'),
            ],
          ),
          if (buttons.isNotEmpty) ...[
            const SizedBox(height: 16),
            Row(
              children: [
                for (var i = 0; i < buttons.length; i++) ...[
                  if (i > 0) const SizedBox(width: 8),
                  Expanded(child: buttons[i]),
                ],
              ],
            ),
          ],
          if (tagline.isNotEmpty) ...[
            const SizedBox(height: 14),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 14),
              child: Text(tagline,
                  textAlign: TextAlign.center,
                  style: GoogleFonts.figtree(fontSize: 14, height: 1.35)),
            ),
          ],
        ],
      ),
    );
  }
}
