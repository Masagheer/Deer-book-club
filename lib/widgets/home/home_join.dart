import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import 'package:deer_bookclub_app/models/club_draft.dart';
import 'package:deer_bookclub_app/widgets/animations/press_scale.dart';
import 'package:deer_bookclub_app/widgets/avatars/club_avatar.dart';
import 'package:deer_bookclub_app/widgets/cards/club_result_card.dart';
import 'package:deer_bookclub_app/widgets/theme/app_colors.dart';

/// Public bookclubs as round pictures in a row.
class ClubsToJoin extends StatelessWidget {
  final List<ClubPreview> clubs;
  final void Function(ClubPreview club) onOpen;
  const ClubsToJoin({super.key, required this.clubs, required this.onOpen});

  @override
  Widget build(BuildContext context) => SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 12),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [for (final c in clubs) _club(context, c)],
        ),
      );

  Widget _club(BuildContext context, ClubPreview c) => PressScale(
        onTap: () => onOpen(c),
        child: SizedBox(
          width: 118,
          child: Column(
            children: [
              ClubAvatar(imageUrl: c.imageUrl, size: 78),
              const SizedBox(height: 8),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 4),
                child: Text(c.name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: GoogleFonts.breeSerif(
                        fontSize: 14, color: context.colors.text)),
              ),
              const SizedBox(height: 1),
              Text(membersLabel(c.memberCount),
                  style: GoogleFonts.figtree(
                      fontSize: 12.5, color: context.colors.textHint)),
              const SizedBox(height: 8),
              Container(
                padding: EdgeInsets.symmetric(
                    horizontal: c.isPending ? 12 : 18, vertical: 6),
                decoration: BoxDecoration(
                  color: c.isPending
                      ? context.colors.softFill
                      : context.colors.brand,
                  borderRadius: BorderRadius.circular(9),
                ),
                child: Text(c.isPending ? 'Requested' : 'Join',
                    style: GoogleFonts.figtree(
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                        color: c.isPending
                            ? context.colors.textHint
                            : Colors.white)),
              ),
            ],
          ),
        ),
      );
}
