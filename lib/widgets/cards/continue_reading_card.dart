import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:google_fonts/google_fonts.dart';

class ContinueReadingCard extends StatelessWidget {
  final String username;
  final String avatarImage;
  final double progress; // 0.0 - 1.0
  final VoidCallback? onTap;

  const ContinueReadingCard({
    super.key,
    required this.username,
    required this.avatarImage,
    required this.progress,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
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
                backgroundImage: AssetImage(avatarImage),
              ),

              const SizedBox(width: 7),

              // Name
              Expanded(
                child: Text(
                  username,
                  style: GoogleFonts.breeSerif(
                    fontSize: 12,
                    color: Colors.black,
                  ),
                ),
              ),

              GestureDetector(
                onTap: onTap,
                child: Text(
                  "Continue Reading",
                  style: GoogleFonts.breeSerif(
                    fontSize: 11,
                    color: const Color(0xFFE74265),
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
                    backgroundColor: const Color(0xFFE8E8E8),
                    valueColor: const AlwaysStoppedAnimation(
                      Color(0xFFF5A9BA),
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
                  color: Colors.black,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class MemberReadingCard extends StatelessWidget{
  final String username;
  final String avatarImage;
  final double progress; // 0.0 - 1.0
  final VoidCallback? onTap;
  final bool? badge;

  const MemberReadingCard({
    super.key,
    required this.username,
    required this.avatarImage,
    required this.progress,
    this.onTap,
    this.badge,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        CircleAvatar(
          radius: 15,
          backgroundImage: AssetImage(avatarImage),
        ),

        const SizedBox(width: 7),

        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Text(
                    username,
                    style: GoogleFonts.breeSerif(
                      fontSize: 12,
                    ),
                  ),

                  if (badge == true)
                    Padding(
                      padding: const EdgeInsets.only(left: 4),
                      child: SvgPicture.asset(
                        'assets/svgs/badge.svg',
                        width: 10,
                      ),
                    ),
                ],
              ),

              const SizedBox(height: 0),

              Row(
                children: [
                  Expanded(
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(999),
                      child: LinearProgressIndicator(
                        value: progress,
                        minHeight: 5,
                        backgroundColor: const Color(0xFFE8E8E8),
                        valueColor: const AlwaysStoppedAnimation(
                          Color(0xFFF5A9BA),
                        ),
                      ),
                    ),
                  ),

                  const SizedBox(width: 12),

                  Text(
                    "${(progress * 100).round()}%",
                    style: GoogleFonts.figtree(
                      fontSize: 12,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ],
    );
  }
}