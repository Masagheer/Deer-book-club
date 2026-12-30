import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:deer_bookclub_app/widgets/avatars/user_avatar.dart';
import 'package:deer_bookclub_app/services/image_cache.dart';
import 'package:deer_bookclub_app/widgets/theme/app_colors.dart';

class ActivityCard extends StatelessWidget {
  final String title;
  final String body;
  final String time;
  final String? imageUrl;
  final bool isClub; // picks the fallback picture
  final VoidCallback? onTap;
  final String? actionLabel;

  const ActivityCard({
    super.key,
    required this.title,
    required this.body,
    required this.time,
    this.imageUrl,
    this.isClub = false,
    this.onTap,
    this.actionLabel,
  });

  @override
  Widget build(BuildContext context) {
    final pink =
        GoogleFonts.figtree(fontSize: 14, color: context.colors.accent);
    final hasImage = imageUrl != null && imageUrl!.isNotEmpty;

    // Clubs use their own picture; people can be a URL OR a bundled 'pfpN'.
    final ImageProvider avatar = isClub
        ? (hasImage
            ? netImage(imageUrl!)
            : const AssetImage('assets/default_bookclub.png') as ImageProvider)
        : avatarProvider(imageUrl);

    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.only(top: 5, bottom: 5, right: 30, left: 30),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            CircleAvatar(radius: 12, backgroundImage: avatar),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Expanded(
                        child: Text(title,
                            style: GoogleFonts.breeSerif(fontSize: 14)),
                      ),
                      const SizedBox(width: 8),
                      Text(time,
                          style: GoogleFonts.figtree(
                              fontSize: 12, color: context.colors.textFaint)),
                    ],
                  ),
                  const SizedBox(height: 4),
                  Text(body,
                      style: GoogleFonts.figtree(
                          fontSize: 12, color: context.colors.textFaint)),
                  if (actionLabel != null) ...[
                    const SizedBox(height: 12),
                    Text(actionLabel!, style: pink),
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
