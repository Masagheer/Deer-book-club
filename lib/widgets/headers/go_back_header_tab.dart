import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:google_fonts/google_fonts.dart';
import '../buttons/go_back_button.dart';

/// The ONE header used everywhere. Turn parts on/off with the parameters:
///
///  - left:   always "Go Back" (label + onPressed)
///  - middle: [pageName] text, OR any [center] widget (e.g. StepProgressBar)
///  - right:  [actionLabel] text button (e.g. "Skip"), OR [icon] / [isLoading]
///
/// Must be a direct child of a Stack (it is a Positioned).
class GoBackHeaderTab extends StatelessWidget {
  final String? pageName;
  final Widget? center;
  final Widget? trailing; // any widget on the right (e.g. "4/4")
  final String goBackLabel;
  final VoidCallback onPressed;
  final String? icon;
  final VoidCallback? onIconPressed;
  final double? iconOpacity;
  final bool? isLoading;
  final String? actionLabel;
  final VoidCallback? onActionPressed;

  // Extra tappable space around the left/right controls.
  // The outer padding is reduced by the same amount, so nothing moves visually.
  static const double _hitPadH = 30; // horizontal extra hit area
  static const double _hitPadV = 14; // vertical extra hit area

  const GoBackHeaderTab({
    super.key,
    this.pageName,
    this.center,
    this.trailing,
    required this.goBackLabel,
    required this.onPressed,
    this.icon,
    this.onIconPressed,
    this.iconOpacity,
    this.isLoading,
    this.actionLabel,
    this.onActionPressed,
  });

  // With a centre widget (progress bar) the row is tight, so use less extra
  // hit area on the inner sides to avoid overflow on narrow phones.
  double get _sideHit => center != null ? 8 : _hitPadH;

  Widget _right() {
    if (trailing != null) {
      return Padding(
        padding: const EdgeInsets.only(
          left: _hitPadH,
          right: 30,
          top: _hitPadV + 8,
          bottom: _hitPadV + 8 + 10,
        ),
        child: trailing,
      );
    }
    if (actionLabel != null) {
      return GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onActionPressed,
        child: Padding(
          padding: EdgeInsets.only(
            left: _sideHit,
            right: 30,
            top: _hitPadV + 8,
            bottom: _hitPadV + 8 + 10,
          ),
          child: Text(
            actionLabel!,
            style: GoogleFonts.figtree(
              color: onActionPressed == null ? Colors.black38 : Colors.black,
              fontSize: 14,
            ),
          ),
        ),
      );
    }

    if (icon != null || isLoading == true) {
      return GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: isLoading == true ? null : onIconPressed,
        child: Padding(
          padding: EdgeInsets.only(
            left: _sideHit,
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
      );
    }

    return const SizedBox();
  }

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
            padding: const EdgeInsets.only(
                left: 0, right: 0, top: 40 - _hitPadV, bottom: 0),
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
                        padding: EdgeInsets.only(
                          left: 30,
                          right: _sideHit,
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

                // CENTER: custom widget (progress bar) or the page title
                Padding(
                  padding: const EdgeInsets.only(bottom: 10),
                  child: center ??
                      (pageName != null
                          ? Text(
                              pageName!,
                              style: GoogleFonts.figtree(
                                color: Colors.black,
                                fontSize: 15,
                                fontWeight: FontWeight.bold,
                              ),
                            )
                          : const SizedBox.shrink()),
                ),

                // RIGHT
                Expanded(
                  child: Align(
                    alignment: Alignment.centerRight,
                    child: _right(),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
