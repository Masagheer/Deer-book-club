import 'dart:io';

import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:deer_bookclub_app/services/image_cache.dart';
import 'package:deer_bookclub_app/widgets/theme/app_colors.dart';

// Bookclub card
class BookclubCard extends StatelessWidget {
  final String bookclubName;
  final String bookclubImage;
  final int? currentBookx;
  final bool isCreator;
  final VoidCallback onTap;

  const BookclubCard({
    super.key,
    required this.bookclubName,
    required this.bookclubImage,
    required this.onTap,
    required this.isCreator,
    this.currentBookx,
  });

  @override
  Widget build(BuildContext context) {
    // Supabase images are URLs.
    // Default/fallback images are local Flutter assets.
    final bool isNetworkImage = bookclubImage.startsWith('http');
    final bool isLocalImage =
      !isNetworkImage && (bookclubImage.startsWith('/') || bookclubImage.contains('\\'));

    return GestureDetector(
      onTap: onTap,
      child: Container(
        height: 68,
        padding: const EdgeInsets.symmetric(
          horizontal: 10,
          vertical: 10,
        ),
        decoration: BoxDecoration(
          color: context.colors.card,
          borderRadius: BorderRadius.circular(10),
          border: Border.all(
            color: context.colors.text.withOpacity(0.08),
            width: 1.2,
          ),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            Row(
              children: [
                Container(
                  width: 45,
                  height: 45,
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(999),
                  ),
                  clipBehavior: Clip.antiAlias,
                  child: isNetworkImage
                      ? Image(
                          image: netImage(bookclubImage),
                          fit: BoxFit.cover,
                          errorBuilder: (context, error, stackTrace) {
                            return Image.asset(
                              'assets/default_bookclub.png',
                              fit: BoxFit.cover,
                            );
                          },
                        )
                      : isLocalImage
                          ? Image.file(
                              File(bookclubImage),
                              fit: BoxFit.cover,
                              errorBuilder: (context, error, stackTrace) {
                                return Image.asset(
                                  'assets/default_bookclub.png',
                                  fit: BoxFit.cover,
                                );
                              },
                            )
                      : Image.asset(
                          bookclubImage,
                          fit: BoxFit.cover,
                        ),
                ),

                const SizedBox(width: 10),

                Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      bookclubName,
                      style: GoogleFonts.breeSerif(
                        fontSize: 13,
                        color: context.colors.text,
                      ),
                    ),

                    currentBookx != null
                        ? Text(
                            currentBookx == 1
                                ? "$currentBookx book currently being read"
                                : "$currentBookx books currently being read",
                            style: GoogleFonts.figtree(
                              fontSize: 10,
                              color: context.colors.textFaint,
                            ),
                          )
                        : const SizedBox(),
                  ],
                ),
              ],
            ),

            isCreator
                ? GestureDetector(
                    onTap: () {},
                    child: SvgPicture.asset(
                      'assets/svgs/edit_pen.svg',
                      width: 15,
                    ),
                  )
                : const SizedBox(),
          ],
        ),
      ),
    );
  }
}