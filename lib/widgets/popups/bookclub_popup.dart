import 'dart:io';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:deer_bookclub_app/widgets/buttons/gradient_button.dart';
import 'package:deer_bookclub_app/widgets/buttons/secondary_button.dart';
import 'package:deer_bookclub_app/services/image_cache.dart';
import 'package:deer_bookclub_app/widgets/layout/screen_fit.dart';
import 'package:deer_bookclub_app/widgets/theme/app_colors.dart';

class BookclubRulesPopup extends StatelessWidget {
  final String? imageUrl;
  final List<String> rules;

  const BookclubRulesPopup({
    super.key,
    this.imageUrl,
    required this.rules,
  });

  @override
  Widget build(BuildContext context) {
    final screenWidth = pageWidth(context);
    final headerHeight = screenWidth * (66/402);

    // final List<String> rules = [
    //   "Be respectful",
    //   "Spoilers must be hidden",
    //   "Spoilers must be hidden",
    //   "No Bullying",
    // ];

    return 
    Stack(
      children: [
        // Body
        Column(
          mainAxisSize: MainAxisSize.min,
          children: [

            // FIXED HEADER AREA
            SizedBox(
              height: headerHeight,
              child: Stack(
                clipBehavior: Clip.none,
                children: [

                  Positioned.fill(
                    child: Image.asset(
                      'assets/popup-curved-top.png',
                      fit: BoxFit.fill,
                      color: context.colors.sheet,
                    ),
                  ),
                ],
              ),
            ),

            // DYNAMIC BODY
            Container(
              width: double.infinity,
              color: context.colors.sheet,

              child: Padding(
                padding: const EdgeInsets.fromLTRB(
                  28,
                  10,
                  28,
                  40,
                ),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [

                      Text(
                        "Bookclub Rules",
                        style: GoogleFonts.breeSerif(
                          fontSize: 22,
                          color: context.colors.text,
                        ),
                      ),

                      const SizedBox(height: 34),

                      ListView.separated(
                        shrinkWrap: true,
                        physics: const NeverScrollableScrollPhysics(),
                        itemCount: rules.length,
                        separatorBuilder: (_, __) => const SizedBox(height: 18),
                        itemBuilder: (context, index) {
                          return Text(
                            "${index + 1}. ${rules[index]}",
                            textAlign: TextAlign.center,
                            style: GoogleFonts.figtree(
                              fontSize: 14,
                              color: context.colors.textFaint,
                              height: 1.4,
                            ),
                          );
                        },
                      ),

                      const SizedBox(height: 40),

                      GradientButton(
                        label: "Done",
                        onPressed: () => Navigator.pop(context),
                      ),
                    ],
                  ),
                ),
              ),
            ],
        ),

        // Profile Image
        Positioned(
          top: 5,
          left: 0,
          right: 0,
          child: Center(
            child: Container(
              width: 65,
              height: 65,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                border: Border.all(color: context.colors.sheet, width: 3),
              ),
              child: ClipOval(
                child: imageUrl != null && imageUrl!.isNotEmpty
                    ? (imageUrl!.startsWith('http://') ||
                            imageUrl!.startsWith('https://'))
                        ? Image(
                            image: netImage(imageUrl!),
                            fit: BoxFit.cover,
                            errorBuilder: (context, error, stackTrace) {
                              return Image.asset(
                                'assets/default_bookclub.png',
                                fit: BoxFit.cover,
                              );
                            },
                          )
                        : (imageUrl!.startsWith('/') ||
                                imageUrl!.contains('\\'))
                            ? Image.file(
                                File(imageUrl!),
                                fit: BoxFit.cover,
                                errorBuilder: (context, error, stackTrace) {
                                  return Image.asset(
                                    'assets/default_bookclub.png',
                                    fit: BoxFit.cover,
                                  );
                                },
                              )
                            : Image.asset(
                                'assets/default_bookclub.png',
                                fit: BoxFit.cover,
                              )
                    : Image.asset(
                        'assets/default_bookclub.png',
                        fit: BoxFit.cover,
                      ),
              ),
            ),
          ),
        ),

        Positioned(
          top: 52,
          right: 22,
          child: GestureDetector(
            onTap: () => Navigator.pop(context),
            child: Container(
              width: 38,
              height: 38,
              decoration: BoxDecoration(
                color: context.colors.softFill,
                shape: BoxShape.circle,
              ),
              child: Icon(
                Icons.close,
                size: 18,
                color: context.colors.textFaint,
              ),
            ),
          ),
        ),
      ],
    );
  }
}


void showBookclubPopup(BuildContext context) {
  showModalBottomSheet(
    context: context,
    backgroundColor: Colors.transparent,
    isScrollControlled: true,
    builder: (context) {
      return BookclubLeavePopup(
        question: "Are you sure you wanna leave this bookclub?",
        firstButtonText: "Leave Bookclub",
        secondButtonText: "Stay in Bookclub",
        firstButtonOnPressed: () {},
        secondButtonOnPressed: () {},
      );
    },
  );
}

class BookclubLeavePopup extends StatelessWidget {
  final String question;
  final String firstButtonText;
  final String secondButtonText;
  final VoidCallback firstButtonOnPressed;
  final VoidCallback secondButtonOnPressed;
  final String? imageUrl; // the bookclub's picture

  /// Shown instead of a bookclub's picture, for something about an account.
  final Widget? avatar;

  const BookclubLeavePopup({
    super.key,
    required this.question,
    required this.firstButtonText,
    required this.secondButtonText,
    required this.firstButtonOnPressed,
    required this.secondButtonOnPressed,
    this.imageUrl,
    this.avatar,
  });

  @override
  Widget build(BuildContext context) {
    final screenWidth = pageWidth(context);
    final headerHeight = screenWidth * (66/402);

    return 
    Stack(
      children: [
        // Body
        Column(
          mainAxisSize: MainAxisSize.min,
          children: [

            // FIXED HEADER AREA
            SizedBox(
              height: headerHeight,
              child: Stack(
                clipBehavior: Clip.none,
                children: [

                  Positioned.fill(
                    child: Image.asset(
                      'assets/popup-curved-top.png',
                      fit: BoxFit.fill,
                      color: context.colors.sheet,
                    ),
                  ),
                ],
              ),
            ),

            // DYNAMIC BODY
            Container(
              width: double.infinity,
              color: context.colors.sheet,

              child: Padding(
                padding: const EdgeInsets.fromLTRB(
                  28,
                  30,
                  28,
                  40,
                ),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    mainAxisAlignment: MainAxisAlignment.center,
                    crossAxisAlignment: CrossAxisAlignment.center,
                    children: [
                      const SizedBox(height: 25),
                      Text(
                        question,
                        // "Are you sure you wanna leave this Bookclub?",
                        textAlign: TextAlign.center,
                        style: GoogleFonts.breeSerif(
                          fontSize: 22,
                          color: context.colors.text,
                        ),
                      ),

                      const SizedBox(height: 34),

                      GradientButton(
                        label: firstButtonText,
                        onPressed: firstButtonOnPressed,
                      ),
                      const SizedBox(height: 10),
                      SecondaryButton(
                        label: secondButtonText,
                        onPressed: secondButtonOnPressed,  
                      ),
                    ],
                  ),
                ),
              ),
            ],
        ),

        // Profile Image
        Positioned(
          top: 5,
          left: 0,
          right: 0,
          child: Center(
            child: Container(
              width: 65,
              height: 65,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                border: Border.all(color: context.colors.sheet, width: 3),
              ),
              child: ClipOval(
                child: avatar != null
                    ? avatar
                    : imageUrl != null && imageUrl!.isNotEmpty
                    ? (imageUrl!.startsWith('http://') ||
                            imageUrl!.startsWith('https://'))
                        ? Image(
                            image: netImage(imageUrl!),
                            fit: BoxFit.cover,
                            errorBuilder: (context, error, stackTrace) {
                              return Image.asset(
                                'assets/default_bookclub.png',
                                fit: BoxFit.cover,
                              );
                            },
                          )
                        : (imageUrl!.startsWith('/') ||
                                imageUrl!.contains('\\'))
                            ? Image.file(
                                File(imageUrl!),
                                fit: BoxFit.cover,
                                errorBuilder: (context, error, stackTrace) {
                                  return Image.asset(
                                    'assets/default_bookclub.png',
                                    fit: BoxFit.cover,
                                  );
                                },
                              )
                            : Image.asset(
                                'assets/default_bookclub.png',
                                fit: BoxFit.cover,
                              )
                    : Image.asset(
                        'assets/default_bookclub.png',
                        fit: BoxFit.cover,
                      ),
              ),
            ),
          ),
        ),

        Positioned(
          top: 52,
          right: 22,
          child: GestureDetector(
            onTap: () => Navigator.pop(context),
            child: Container(
              width: 38,
              height: 38,
              decoration: BoxDecoration(
                color: context.colors.softFill,
                shape: BoxShape.circle,
              ),
              child: Icon(
                Icons.close,
                size: 18,
                color: context.colors.textFaint,
              ),
            ),
          ),
        ),
      ],
    );
  }
}
