import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:google_fonts/google_fonts.dart';
import '../buttons/go_back_button.dart';

class GoBackHeaderTab extends StatelessWidget {
  final String pageName;
  final String goBackLabel;
  final VoidCallback onPressed;
  final String? icon;
  final VoidCallback? onIconPressed;
  final double? iconOpacity;
  final bool? isLoading;

  // Extra tappable space around the left/right controls.
  // The outer padding is reduced by the same amount, so nothing moves visually.
  static const double _hitPadH = 30; // horizontal extra hit area
  static const double _hitPadV = 14; // vertical extra hit area

  const GoBackHeaderTab({
    super.key,
    required this.pageName,
    required this.goBackLabel,
    required this.onPressed,
    this.icon,
    this.onIconPressed,
    this.iconOpacity,
    this.isLoading,
  });

  @override
  Widget build(BuildContext context) {
    return Positioned(
      top: 0,
      left: 0,
      right: 0,
      child: ClipRRect(
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: 20, sigmaY: 20),
          child: Container(
            // Original padding minus the hit padding we add back inside.
            // left/right: 30 - 30 = 0, top: 40 - 14 = 26, bottom: 10 - 14 -> see below
            padding: const EdgeInsets.only(left: 0, right: 0, top: 40 - _hitPadV, bottom: 0),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                // LEFT
                Expanded(
                  child: Align(
                    alignment: Alignment.centerLeft,
                    child: GestureDetector(
                      behavior: HitTestBehavior.opaque,
                      onTap: onPressed,
                      child: Padding(
                        // 30 (original side padding) + extra hit area on the left,
                        // extra on the right/top/bottom
                        padding: const EdgeInsets.only(
                          left: 30,
                          right: _hitPadH,
                          top: _hitPadV,
                          bottom: _hitPadV + 10,
                        ),
                        child: GoBackButton(
                          label: goBackLabel,
                          onPressed: onPressed,
                        ),
                      ),
                    ),
                  ),
                ),

                // CENTER TITLE
                Padding(
                  padding: const EdgeInsets.only(bottom: 10 - 0),
                  child: Text(
                    pageName,
                    style: GoogleFonts.figtree(
                      color: Colors.black,
                      fontSize: 15,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),

                // RIGHT ICON
                // RIGHT ICON
                Expanded(
                  child: Align(
                    alignment: Alignment.centerRight,
                    child: (icon != null || isLoading == true)
                        ? GestureDetector(
                            behavior: HitTestBehavior.opaque,
                            onTap: isLoading == true ? null : onIconPressed,
                            child: Padding(
                              padding: const EdgeInsets.only(
                                left: _hitPadH,
                                right: 30, // original side padding
                                top: _hitPadV + 12,
                                bottom: _hitPadV + 12 + 10,
                              ),
                              child: isLoading == true
                                  ? const SizedBox(
                                      width: 20,
                                      height: 20,
                                      child: CircularProgressIndicator(
                                        strokeWidth: 2.5,
                                        color: Color(0xFFE74265),
                                      ),
                                    )
                                  : Opacity(
                                      opacity: iconOpacity ?? 1.0,
                                      child: SvgPicture.asset(icon!, width: 20),
                                    ),
                            ),
                          )
                        : const SizedBox(),
                  ),
                ),
                // Expanded(
                //   child: Align(
                //     alignment: Alignment.centerRight,
                //     child: icon != null
                //         ? GestureDetector(
                //             behavior: HitTestBehavior.opaque,
                //             onTap: onIconPressed,
                //             child: Padding(
                //               padding: const EdgeInsets.only(
                //                 left: _hitPadH,
                //                 right: 30, // original side padding
                //                 top: _hitPadV + 12,
                //                 bottom: _hitPadV + 12 + 10,
                //               ),
                //               child: Opacity(
                //                 opacity: iconOpacity ?? 1.0,
                //                 child: SvgPicture.asset(icon!, width: 20),
                //               ),
                //             ),
                //           )
                //         : const SizedBox(),
                //   ),
                // ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}