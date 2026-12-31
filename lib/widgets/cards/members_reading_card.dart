import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:deer_bookclub_app/services/avatar_image.dart';
import 'package:deer_bookclub_app/widgets/theme/app_colors.dart';

class MemberReadingCard extends StatelessWidget{
  final String username;
  final String avatarImage;
  final double? progress; // 0.0 - 1.0
  final VoidCallback? onTap;
  final bool? badge;
  final int? stars;
  final VoidCallback? onProfileTap;

  const MemberReadingCard({
    super.key,
    required this.username,
    required this.avatarImage,
    this.progress,
    this.onTap,
    this.badge,
    this.stars,
    this.onProfileTap,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        GestureDetector(
          onTap: onProfileTap,
          child: CircleAvatar(
            radius: 15,
            backgroundImage: avatarProvider(avatarImage),
          ),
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

              // progress
              progress != null
              ? Row(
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
                    "${(progress! * 100).round()}%",
                    style: GoogleFonts.figtree(
                      fontSize: 12,
                    ),
                  ),
                ],
              ):
              SizedBox()
              ,
            ],
          ),
        ),
        
        // Stars
        stars != null
        ? Container(
          // width: 120,
          child: Row(
            children: [
              for (int i = 0; i < stars!; i++)...[
                SvgPicture.asset('assets/svgs/filled_star.svg',
                width: 15,
                height: 15,
                ),
                SizedBox(width: 5,),
              ],
              for (int i = 0; i < 5-stars!; i++)...[
                SvgPicture.asset('assets/svgs/outline_star.svg',
                width: 15,
                height: 15,
                ),
                SizedBox(width: 5,),
              ]
            ],
          )
        )
        : SizedBox(),
      ],
    );
  }
}