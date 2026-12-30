import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:deer_bookclub_app/widgets/theme/app_colors.dart';

class BookCardHorizontal extends StatelessWidget{
  final VoidCallback crossBtn;

  const BookCardHorizontal({
    super.key,
    required this.crossBtn,
  });

  @override
  Widget build(BuildContext context) {
    return Stack(
      children: [
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [

            // COVER
            ClipRRect(
              borderRadius: BorderRadius.circular(8),
              child: Image.asset(
                'assets/bookcover.png',
                width: 58,
                height: 88,
                fit: BoxFit.cover,
              ),
            ),

            const SizedBox(width: 12),

            // INFO
            Expanded(
              child: Column(
                crossAxisAlignment:
                    CrossAxisAlignment.start,
                children: [

                  // TITLE + RADIO
                  Row(
                    mainAxisAlignment:
                        MainAxisAlignment.spaceBetween,

                    crossAxisAlignment:
                        CrossAxisAlignment.start,

                    children: [

                      Expanded(
                        child: Text(
                          "One Dark Window",
                          style: GoogleFonts.breeSerif(
                            fontSize: 14,
                            color: context.colors.text,
                          ),
                        ),
                      ),
                    ],
                  ),

                  const SizedBox(height: 6),

                  // DESCRIPTION
                  RichText(
                    text: TextSpan(
                      style: GoogleFonts.figtree(
                        fontSize: 12,
                        color: context.colors.textSoft,
                        height: 1.4,
                      ),

                      children: [

                        const TextSpan(
                          text:
                              "Elspeth needs a monster. The monster needs her. Elspeth Spindle needs more than luck to stay safe. ",
                        ),

                        WidgetSpan(
                          alignment:
                              PlaceholderAlignment.middle,

                          child: GestureDetector(
                            onTap: () {

                              // Navigator.push(
                              //   context,
                              //   MaterialPageRoute(
                              //     builder: (context) =>
                              //         const BookclubDetailsPage(),
                              //   ),
                              // );
                            },

                            child: Text(
                              "more",
                              style: GoogleFonts.figtree(
                                color:
                                    context.colors.accent,

                                fontWeight:
                                    FontWeight.w600,
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),

                  const SizedBox(height: 12),
                ],
              ),
            ),
          ],
        ),

        // Cross
        Positioned(
          top: 0,
          right: 0,
          child: GestureDetector(
            onTap: crossBtn,
            child: SizedBox(
              width: 30,
              height: 30,
              child: 
                 IconButton(
                  onPressed: crossBtn, 
                  icon: Icon(Icons.close,
                  size: 18,
                  color: context.colors.accent,
                  )
                ),
              ),
          ),
        ),
      ],
    );
  }
}