import 'package:flutter/material.dart';
// import 'package:flutter_svg/flutter_svg.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:deer_bookclub_app/widgets/theme/app_colors.dart';

class PollCard extends StatefulWidget {
  const PollCard({super.key});

  @override
  State<PollCard> createState() => _PollCardState();
}

class _PollCardState extends State<PollCard> {
  bool selected = false;
  double progress = 0.15;

  void vote() {
    setState(() {
      selected = !selected;

      progress = selected ? 0.75 : 0.15;
    });
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: vote,

      child: AnimatedContainer(
        duration: const Duration(milliseconds: 280),
        curve: Curves.easeOut,

        margin: const EdgeInsets.only(bottom: 14),
        padding: const EdgeInsets.all(12),

        decoration: BoxDecoration(
          color: context.colors.card,

          borderRadius: BorderRadius.circular(12),

          border: Border.all(
            color: selected
                ? const Color(0xFFE74265).withOpacity(0.3)
                : context.colors.text.withOpacity(0.06),
          ),

          boxShadow: selected
              ? [
                  BoxShadow(
                    color: const Color(0xFFE74265)
                        .withOpacity(0.08),
                    blurRadius: 18,
                    spreadRadius: 1,
                  ),
                ]
              : [],
        ),

        child: Row(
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

                      AnimatedContainer(
                        duration:
                            const Duration(milliseconds: 220),

                        curve: Curves.easeOut,

                        width: 24,
                        height: 24,

                        decoration: BoxDecoration(
                          shape: BoxShape.circle,

                          border: Border.all(
                            color:
                                context.colors.accent,
                            width: 1.5,
                          ),

                          color: selected
                              ? const Color(0xFFE74265)
                              : Colors.transparent,
                        ),

                        child: AnimatedScale(
                          duration:
                              const Duration(milliseconds: 200),

                          scale: selected ? 1 : 0,

                          child: const Icon(
                            Icons.check,
                            size: 14,
                            color: Colors.white,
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

                  // PROGRESS
                  TweenAnimationBuilder<double>(
                    tween: Tween(
                      begin: 0,
                      end: progress,
                    ),

                    duration:
                        const Duration(milliseconds: 450),

                    curve: Curves.easeOutCubic,

                    builder: (
                      context,
                      value,
                      child,
                    ) {
                      return ClipRRect(
                        borderRadius:
                            BorderRadius.circular(999),

                        child: LinearProgressIndicator(
                          value: value,
                          minHeight: 6,

                          backgroundColor:
                              context.colors.track,

                          valueColor:
                              const AlwaysStoppedAnimation(
                            Color(0xFFE74265),
                          ),
                        ),
                      );
                    },
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}