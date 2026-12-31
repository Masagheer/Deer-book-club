import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:deer_bookclub_app/services/avatar_image.dart';
import 'package:deer_bookclub_app/widgets/theme/app_colors.dart';

class ContinueReadingCard extends StatelessWidget {
  final String username;
  final String avatarImage;
  final double progress; // 0.0 - 1.0
  final String label;
  final VoidCallback? onTap;

  const ContinueReadingCard({
    super.key,
    required this.username,
    required this.avatarImage,
    required this.progress,
    this.label = 'Continue Reading',
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: context.colors.card,
        borderRadius: BorderRadius.circular(22),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.06),
            blurRadius: 20,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Column(
        children: [
          Row(
            children: [
              // Avatar
              CircleAvatar(
                radius: 10,
                backgroundImage: avatarProvider(avatarImage),
              ),

              const SizedBox(width: 7),

              // Name
              Expanded(
                child: Text(
                  username,
                  style: GoogleFonts.breeSerif(
                    fontSize: 12,
                    color: context.colors.text,
                  ),
                ),
              ),

              GestureDetector(
                onTap: onTap,
                child: Text(
                  label,
                  style: GoogleFonts.breeSerif(
                    fontSize: 11,
                    color: context.colors.accent,
                  ),
                ),
              ),
            ],
          ),

          const SizedBox(height: 5),

          Row(
            children: [
              Expanded(
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(999),
                  child: LinearProgressIndicator(
                    value: progress,
                    minHeight: 5,
                    backgroundColor: context.colors.track,
                    valueColor: AlwaysStoppedAnimation(
                      context.colors.tone(const Color(0xFFF5A9BA)),
                    ),
                  ),
                ),
              ),

              const SizedBox(width: 12),

              Text(
                "${(progress * 100).round()}%",
                style: GoogleFonts.figtree(
                  fontSize: 11,
                  fontWeight: FontWeight.w600,
                  color: context.colors.text,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}