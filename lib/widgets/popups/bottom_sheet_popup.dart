import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:deer_bookclub_app/widgets/animations/staggered_entrance.dart';
import 'package:deer_bookclub_app/widgets/buttons/animated_gradient_button.dart';
import 'package:deer_bookclub_app/widgets/buttons/pressable_text_button.dart';
import 'package:deer_bookclub_app/widgets/common/tap_target.dart';
import 'package:deer_bookclub_app/widgets/theme/brand_colors.dart';
import 'package:deer_bookclub_app/widgets/theme/app_colors.dart';

/// Success popup that slides up from the bottom.
///
/// Existing callers keep working unchanged (same name + required params).
/// New optional behaviour:
///  - [showCloseButton]: small round X in the top-right corner.
///  - [dismissOnOutsideTap]: tapping the dimmed area behaves exactly like Done.
///
/// Done, the X and an outside tap all run [onPressed] (unless [onDismissed]
/// gives the X and outside tap their own action) — and only ONCE, so a
/// double tap can never navigate twice. Swipe-down and the Android back button
/// are blocked on purpose; the only way out is [onPressed].
Future<void> SuccessBottomSheetPopup(
  BuildContext context, {
  required String title,
  required String paragraph,
  required String buttonText,
  required VoidCallback onPressed,
  bool showCloseButton = false,
  bool dismissOnOutsideTap = false,
  // Same popup, different look: pass an icon (e.g. Icons.priority_high_rounded)
  // instead of the drawn checkmark, and an optional second text button.
  IconData? icon,
  String? secondaryButtonText,
  VoidCallback? onSecondaryPressed,
  // What the X and an outside tap do. Default: the same as the main button.
  VoidCallback? onDismissed,
}) {
  var handled = false;
  void handleOnce() {
    if (handled) return;
    handled = true;
    onPressed();
  }

  void handleSecondaryOnce() {
    if (handled) return; // only ONE action can ever run
    handled = true;
    onSecondaryPressed?.call();
  }

  void handleDismissOnce() {
    if (handled) return;
    handled = true;
    (onDismissed ?? onPressed)();
  }

  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    isDismissible: false, // we handle outside taps ourselves (see below)
    enableDrag: false,
    backgroundColor: Colors.transparent,
    barrierColor: Colors.black.withValues(alpha: 0.45),
    builder: (_) => PopScope(
      canPop: false,
      child: _SuccessSheet(
        title: title,
        paragraph: paragraph,
        buttonText: buttonText,
        onDone: handleOnce,
        onDismiss: handleDismissOnce,
        showCloseButton: showCloseButton,
        dismissOnOutsideTap: dismissOnOutsideTap,
        icon: icon,
        secondaryButtonText: secondaryButtonText,
        onSecondary: handleSecondaryOnce,
      ),
    ),
  );
}

class _SuccessSheet extends StatefulWidget {
  final String title;
  final String paragraph;
  final String buttonText;
  final VoidCallback onDone;
  final VoidCallback onDismiss;
  final bool showCloseButton;
  final bool dismissOnOutsideTap;
  final IconData? icon;
  final String? secondaryButtonText;
  final VoidCallback onSecondary;

  const _SuccessSheet({
    required this.title,
    required this.paragraph,
    required this.buttonText,
    required this.onDone,
    required this.onDismiss,
    required this.showCloseButton,
    required this.dismissOnOutsideTap,
    required this.icon,
    required this.secondaryButtonText,
    required this.onSecondary,
  });

  @override
  State<_SuccessSheet> createState() => _SuccessSheetState();
}

class _SuccessSheetState extends State<_SuccessSheet>
    with SingleTickerProviderStateMixin {
  // One controller drives everything inside the sheet.
  late final AnimationController _c = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1300),
  );

  late final CurvedAnimation _circle = CurvedAnimation(
    parent: _c,
    curve: const Interval(0.0, 0.40, curve: Curves.easeOutBack),
  );
  late final CurvedAnimation _check = CurvedAnimation(
    parent: _c,
    curve: const Interval(0.30, 0.65, curve: Curves.easeOut),
  );

  @override
  void initState() {
    super.initState();
    // Let the sheet finish sliding up first.
    Future.delayed(const Duration(milliseconds: 250), () {
      if (mounted) _c.forward();
    });
  }

  @override
  void dispose() {
    _circle.dispose();
    _check.dispose();
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final h = MediaQuery.sizeOf(context).height;
    final bottom = MediaQuery.paddingOf(context).bottom;
    final sheetH = (h * 0.45).clamp(340.0, 460.0).toDouble() +
        (widget.secondaryButtonText != null ? 60 : 0);

    return Stack(
      children: [
        // The transparent area above the sheet = "outside".
        Positioned.fill(
          child: GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: widget.dismissOnOutsideTap ? widget.onDismiss : null,
          ),
        ),
        Align(
          alignment: Alignment.bottomCenter,
          child: Container(
            width: double.infinity,
            height: sheetH + bottom,
            padding: EdgeInsets.fromLTRB(20, 12, 20, 16 + bottom),
            decoration: BoxDecoration(
              color: context.colors.sheet,
              borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
            ),
            child: Stack(
              children: [
                Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    AnimatedBuilder(
                      animation: _c,
                      builder: (context, _) => Transform.scale(
                        scale: _circle.value,
                        child: Container(
                          width: 76,
                          height: 76,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: kBrandPink,
                            boxShadow: [
                              BoxShadow(
                                color: kBrandPink.withValues(alpha: 0.32),
                                blurRadius: 18,
                                offset: const Offset(0, 8),
                              ),
                            ],
                          ),
                          // The checkmark draws itself with a stroke animation.
                          child: widget.icon != null
                              ? Icon(widget.icon, color: Colors.white, size: 38)
                              : CustomPaint(
                                  painter: _CheckPainter(_check.value),
                                ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 20),
                    StaggeredEntrance(
                      parent: _c,
                      start: 0.45,
                      end: 0.72,
                      child: Text(
                        widget.title,
                        textAlign: TextAlign.center,
                        style: GoogleFonts.breeSerif(
                          fontSize: 28,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ),
                    const SizedBox(height: 5),
                    StaggeredEntrance(
                      parent: _c,
                      start: 0.52,
                      end: 0.80,
                      child: Text(
                        widget.paragraph,
                        textAlign: TextAlign.center,
                        style: GoogleFonts.figtree(
                          fontSize: 16,
                          color: context.colors.textSoft,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ),
                    const SizedBox(height: 30),
                    StaggeredEntrance(
                      parent: _c,
                      start: 0.62,
                      end: 0.95,
                      child: AnimatedGradientButton(
                        label: widget.buttonText,
                        onPressed: widget.onDone,
                      ),
                    ),
                    if (widget.secondaryButtonText != null)
                      StaggeredEntrance(
                        parent: _c,
                        start: 0.7,
                        end: 1.0,
                        child: PressableTextButton(
                          label: widget.secondaryButtonText!,
                          onPressed: widget.onSecondary,
                        ),
                      ),
                  ],
                ),
                if (widget.showCloseButton)
                  Positioned(
                    top: 0,
                    right: 0,
                    child: StaggeredEntrance(
                      parent: _c,
                      start: 0.10,
                      end: 0.40,
                      dy: 0,
                      child: TapTarget(
                        minSize: 48,
                        onTap: widget.onDismiss,
                        child: Container(
                          width: 36,
                          height: 36,
                          decoration: BoxDecoration(
                            color: context.colors.softFill,
                            shape: BoxShape.circle,
                          ),
                          child: Icon(Icons.close_rounded,
                              size: 19, color: context.colors.textHint),
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

/// Draws the white checkmark progressively (0 → 1).
class _CheckPainter extends CustomPainter {
  final double progress;
  _CheckPainter(this.progress);

  @override
  void paint(Canvas canvas, Size size) {
    if (progress <= 0) return;

    final path = Path()
      ..moveTo(size.width * 0.28, size.height * 0.52)
      ..lineTo(size.width * 0.44, size.height * 0.67)
      ..lineTo(size.width * 0.72, size.height * 0.36);

    final metric = path.computeMetrics().first;
    final partial = metric.extractPath(0, metric.length * progress.clamp(0.0, 1.0));

    canvas.drawPath(
      partial,
      Paint()
        ..color = Colors.white
        ..style = PaintingStyle.stroke
        ..strokeWidth = 5
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round,
    );
  }

  @override
  bool shouldRepaint(_CheckPainter old) => old.progress != progress;
}
