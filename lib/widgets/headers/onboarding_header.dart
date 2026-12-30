import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:deer_bookclub_app/widgets/common/tap_target.dart';
import 'package:deer_bookclub_app/widgets/theme/app_colors.dart';

/// "Go Back" + step progress bars. Reused by every onboarding step.
/// Pass [onBack] = null on a step where going back isn't allowed.
class OnboardingHeader extends StatefulWidget {
  final int step; // 1-based
  final int total;
  final VoidCallback? onBack;

  const OnboardingHeader({
    super.key,
    required this.step,
    this.total = 4,
    this.onBack,
  });

  @override
  State<OnboardingHeader> createState() => _OnboardingHeaderState();
}

class _OnboardingHeaderState extends State<OnboardingHeader> {
  bool _filled = false;

  @override
  void initState() {
    super.initState();
    // Fill the active bars shortly after the page appears.
    Future.delayed(const Duration(milliseconds: 350), () {
      if (mounted) setState(() => _filled = true);
    });
  }

  @override
  Widget build(BuildContext context) {
    final bars = Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        for (var i = 0; i < widget.total; i++) ...[
          if (i > 0) const SizedBox(width: 6),
          _Segment(
            filled: _filled && i < widget.step,
            delayMs: i * 90,
          ),
        ],
      ],
    );

    return SizedBox(
      height: 48,
      child: Row(
        mainAxisAlignment: widget.onBack == null
            ? MainAxisAlignment.center
            : MainAxisAlignment.start,
        children: [
          if (widget.onBack != null) ...[
            TapTarget(
              minSize: 48,
              alignment: Alignment.centerLeft,
              onTap: widget.onBack,
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(Icons.chevron_left_rounded,
                      size: 24, color: context.colors.text),
                  const SizedBox(width: 2),
                  Text(
                    'Go Back',
                    style: GoogleFonts.figtree(
                      fontSize: 14,
                      color: context.colors.text,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 20),
          ],
          bars,
        ],
      ),
    );
  }
}

class _Segment extends StatelessWidget {
  final bool filled;
  final int delayMs;
  const _Segment({required this.filled, required this.delayMs});

  @override
  Widget build(BuildContext context) {
    const w = 34.0;
    return Container(
      width: w,
      height: 5,
      decoration: BoxDecoration(
        color: context.colors.track,
        borderRadius: BorderRadius.circular(3),
      ),
      alignment: Alignment.centerLeft,
      child: TweenAnimationBuilder<double>(
        tween: Tween<double>(begin: 0, end: filled ? 1 : 0),
        duration: Duration(milliseconds: 450 + delayMs),
        curve: Curves.easeOutCubic,
        builder: (context, t, _) => Container(
          width: w * t,
          height: 5,
          decoration: BoxDecoration(
            color: const Color(0xFFE74265),
            borderRadius: BorderRadius.circular(3),
          ),
        ),
      ),
    );
  }
}