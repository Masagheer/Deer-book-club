import 'dart:math' as math;
import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:google_fonts/google_fonts.dart';
import '../buttons/go_back_button.dart';
import 'package:deer_bookclub_app/widgets/layout/screen_fit.dart';
import 'package:deer_bookclub_app/widgets/theme/app_colors.dart';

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

  /// Empty space a page needs on top, inside its SafeArea, so that this header
  /// doesn't cover anything on phones with a short or a tall status bar.
  static double room(BuildContext context) =>
      math.max(60.0, 110.0 - MediaQuery.paddingOf(context).top);

  const GoBackHeaderTab({
    super.key,
    this.pageName,
    this.center,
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

  Widget _right(BuildContext context) {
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
              color: onActionPressed == null ? context.colors.textHint : context.colors.text,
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
              ? SizedBox(
                  width: 20,
                  height: 20,
                  child: CircularProgressIndicator(
                    strokeWidth: 2.5,
                    color: context.colors.accent,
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
            padding: EdgeInsets.only(
                left: 0, right: 0, top: headerTop(context) - _hitPadV, bottom: 0),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                // LEFT
                // LEFT: the whole left half is tappable
                Expanded(
                  child: GestureDetector(
                    behavior: HitTestBehavior.opaque,
                    onTap: onPressed,
                    child: Padding(
                      padding: const EdgeInsets.only(
                        left: 30,
                        top: _hitPadV,
                        bottom: _hitPadV + 10,
                      ),
                      child: Align(
                        alignment: Alignment.centerLeft,
                        heightFactor: 1,
                        child: FittedBox(
                          fit: BoxFit.scaleDown, // only shrinks on very narrow phones
                          child: GoBackButton(
                            label: goBackLabel,
                            onPressed: onPressed,
                          ),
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
                                color: context.colors.text,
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
                    child: _right(context),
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