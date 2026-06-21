import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

class CheckBox extends StatefulWidget {
  final String title;
  final String desc;
  final bool? checked;

  const CheckBox({
    super.key,
    required this.title,
    required this.desc,  
    this.checked,
  });

  @override
  State<CheckBox> createState() => _CheckBoxState();
}

// checkbox
class _CheckBoxState extends State<CheckBox> {
  bool selected = false;

  @override
  void initState() {
    super.initState();

    widget.checked != null ? selected = true : selected = false;
  }

  void vote() {
    setState(() {
      selected = !selected;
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
          color: Colors.white,

          borderRadius: BorderRadius.circular(12),

          // border: Border.all(
          //   color: selected
          //       ? const Color(0xFFE74265).withOpacity(0.3)
          //       : Colors.black.withOpacity(0.06),
          // ),

          // boxShadow: selected
          //     ? [
          //         BoxShadow(
          //           color: const Color(0xFFE74265)
          //               .withOpacity(0.08),
          //           blurRadius: 18,
          //           spreadRadius: 1,
          //         ),
          //       ]
          //     : [],
        ),

        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [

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
                          widget.title,
                          style: GoogleFonts.figtree(
                            fontSize: 13,
                            color: Colors.black,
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
                                const Color(0xFFE74265),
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
                        fontSize: 11,
                        color: const Color(0xFF4B4B4B),
                        height: 1.4,
                      ),

                      children: [

                        TextSpan(
                          text:
                              widget.desc,
                        ),
                      ],
                    ),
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