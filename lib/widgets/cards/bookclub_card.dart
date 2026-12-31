import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:deer_bookclub_app/widgets/animations/press_scale.dart';
import 'package:deer_bookclub_app/widgets/avatars/club_avatar.dart';
import 'package:deer_bookclub_app/widgets/theme/app_colors.dart';

/// A bookclub in a list: the Bookclubs page, its search, and profiles.
class BookclubCard extends StatelessWidget {
  final String name;
  final String? imageUrl;

  /// How many books it is reading now. null = not known, so not shown.
  final int? reading;

  /// Shows the pen, for owners and admins.
  final bool canEdit;
  final VoidCallback onTap;

  const BookclubCard({
    super.key,
    required this.name,
    required this.imageUrl,
    required this.onTap,
    this.reading,
    this.canEdit = false,
  });

  @override
  Widget build(BuildContext context) {
    return PressScale(
      onTap: onTap,
      child: Container(
        constraints: const BoxConstraints(minHeight: 68),
        padding: const EdgeInsets.all(10),
        decoration: BoxDecoration(
          color: context.colors.card,
          borderRadius: BorderRadius.circular(10),
          border: Border.all(
            color: context.colors.text.withValues(alpha: 0.08),
            width: 1.2,
          ),
        ),
        child: Row(
          children: [
            ClubAvatar(imageUrl: imageUrl, size: 45),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: GoogleFonts.breeSerif(
                        fontSize: 13, color: context.colors.text),
                  ),
                  if (reading != null)
                    Text(
                      reading == 1
                          ? '1 book currently being read'
                          : '$reading books currently being read',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: GoogleFonts.figtree(
                          fontSize: 10, color: context.colors.textFaint),
                    ),
                ],
              ),
            ),
            if (canEdit) ...[
              const SizedBox(width: 10),
              SvgPicture.asset('assets/svgs/edit_pen.svg', width: 15),
            ],
          ],
        ),
      ),
    );
  }
}
