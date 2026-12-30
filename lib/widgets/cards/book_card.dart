import 'dart:io';

import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:deer_bookclub_app/widgets/theme/app_colors.dart';

class BookCard extends StatelessWidget{
  final String bookPath;
  final String title;
  final String author;
  final String? bookCover;
  final double progress;
  final String? clubImage;
  final VoidCallback onClick;
  final VoidCallback? onLongPress;
  final bool isEditMode;
  final bool isSelected;

  /// Called when the user taps the edit pencil in edit mode.
  final void Function(String bookPath)? onEditCover;

  const BookCard({
    super.key,
    required this.bookPath,
    required this.title,
    required this.author,
    this.bookCover,
    required this.progress,
    this.clubImage,
    required this.onClick,
    this.onLongPress,
    required this.isEditMode,
    this.onEditCover,
    this.isSelected = false,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onClick,
      onLongPress: onLongPress,
        child: AnimatedContainer(
          duration: const Duration(microseconds: 250),
          padding: const EdgeInsets.symmetric(
            vertical: 6,
            horizontal: 8,
          ),
          decoration: BoxDecoration(
            color: isSelected && isEditMode
                ? const Color(0xFFE74265).withOpacity(0.08)
                : Colors.transparent,
            borderRadius: BorderRadius.circular(10),
          ),
          child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Stack(
              alignment: Alignment.center,
              children: [
                // Book Cover
                ClipRRect(
                  borderRadius: BorderRadius.circular(5),
                  child: 
                  bookCover != null ?
                  Image.file(File(bookCover!), fit: BoxFit.cover, width: 50, height: 72,) :
                  Image.asset('assets/bookplaceholder.png', fit: BoxFit.cover, width: 50, height: 72,)
                  ,
                ),
              
              if (isEditMode)
                GestureDetector(
                  onTap: (){
                    onEditCover?.call(bookPath);
                  },
                  child: Container(
                    width: 36,
                    height: 36,
                    decoration: const BoxDecoration(
                      shape: BoxShape.circle,
                      color: Colors.white,
                    ),
                    child: Icon(
                      Icons.edit,
                      color: context.colors.accent,
                      size: 20,
                    ),
                  ),
                ),
                
              
              ],
            ),


            const SizedBox(width: 16),

            // Right Side
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  SizedBox(height: 7,),

                  /// TOP ROW
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [

                      /// TITLE + AUTHOR
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              title,
                              style: GoogleFonts.breeSerif(
                                fontSize: 14,
                                color: context.colors.text,
                                height: 1.1,
                              ),
                            ),

                            const SizedBox(height: 4),

                            Text(
                              author,
                              style: GoogleFonts.figtree(
                                fontSize: 12,
                                color: context.colors.textHint,
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                          ],
                        ),
                      ),

                      // const SizedBox(width: 10),

                      /// BOOK CLUB ICON
                      clubImage != null ? 
                      ClipOval(
                        child: Image.asset(
                          clubImage!,
                          width: 30,
                          height: 30,
                          fit: BoxFit.cover,
                        ),
                      )
                      :
                      SizedBox(width: 30, height: 30,)
                      ,
                    ],
                  ),

                  const SizedBox(height: 7),

                  /// PROGRESS ROW
                  Row(
                    children: [

                      /// PROGRESS BAR
                      Expanded(
                        child: Stack(
                          children: [

                            // Grey Background Bar
                            Container(
                              height: 5,
                              decoration: BoxDecoration(
                                color: context.colors.track,
                                borderRadius: BorderRadius.circular(20),
                              ),
                            ),

                            // Pink Progress
                            FractionallySizedBox(
                              widthFactor: progress, // 36%
                              child: Container(
                                height: 5,
                                decoration: BoxDecoration(
                                  gradient: const LinearGradient(
                                    colors: [
                                      Color(0xFFE64673),
                                      Color(0xFFF4A6B7),
                                    ],
                                  ),
                                  borderRadius: BorderRadius.circular(20),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),

                      const SizedBox(width: 5),

                      /// PERCENTAGE
                      Text(
                        "${(progress * 100).toInt()}%",
                        style: GoogleFonts.figtree(
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                          color: context.colors.text,
                        ),
                      ),
                    ],
                  ),
                  SizedBox(height: 20,),
                ],
              ),
            ),
          ],
        )
      )
    ); 
  }
}