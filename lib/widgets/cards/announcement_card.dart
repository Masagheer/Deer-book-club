import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:deer_bookclub_app/widgets/theme/app_colors.dart';

class AnnouncementCard extends StatelessWidget {
  final String title;
  final String message;
  final String date;
  final String time;

  const AnnouncementCard({
    super.key,
    required this.title,
    required this.message,
    required this.date,
    required this.time,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: context.colors.card,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: context.colors.text.withOpacity(0.1),
        ),
      ),
      child: IntrinsicHeight(
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Pink accent bar
            Container(
              width: 5,
              decoration: BoxDecoration(
                color: context.colors.tone(const Color(0xFFF5B7C4)),
                borderRadius: BorderRadius.circular(20),
              ),
            ),

            const SizedBox(width: 12),

            // Text
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: GoogleFonts.breeSerif(
                      fontSize: 14,
                      color: context.colors.text,
                    ),
                  ),

                  const SizedBox(height: 4),

                  Text(
                    message,
                    style: GoogleFonts.figtree(
                      fontSize: 12,
                      color: context.colors.textFaint,
                    ),
                  ),
                ],
              ),
            ),

            const SizedBox(width: 12),

            // Date
            Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Text(
                  date,
                  style: GoogleFonts.figtree(
                    fontSize: 11,
                    color: context.colors.textFaint,
                  ),
                ),

                const SizedBox(height: 4),

                Text(
                  time,
                  style: GoogleFonts.figtree(
                    fontSize: 11,
                    color: context.colors.textFaint,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}