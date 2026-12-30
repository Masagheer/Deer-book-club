import 'package:flutter/material.dart';
import 'package:deer_bookclub_app/widgets/theme/brand_colors.dart';
import 'package:deer_bookclub_app/widgets/theme/app_colors.dart';

/// Onboarding progress (e.g. step 1 of 4). The active segments fill in with
/// a short animation shortly after the page appears.
class StepProgressBar extends StatefulWidget {
  final int step; // 1-based
  final int total;
  final double segmentWidth;

  /// Segments before this index start already filled (coming from the
  /// previous step), so only the NEW segment animates.
  final int previousStep;

  const StepProgressBar({
    super.key,
    required this.step,
    this.total = 4,
    this.segmentWidth = 22,
    this.previousStep = 0,
  });

  @override
  State<StepProgressBar> createState() => _StepProgressBarState();
}

class _StepProgressBarState extends State<StepProgressBar> {
  bool _filled = false;

  @override
  void initState() {
    super.initState();
    Future.delayed(const Duration(milliseconds: 350), () {
      if (mounted) setState(() => _filled = true);
    });
  }

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        for (var i = 0; i < widget.total; i++) ...[
          if (i > 0) const SizedBox(width: 5),
          _Segment(
            width: widget.segmentWidth,
            filled: i < widget.previousStep || (_filled && i < widget.step),
            startFilled: i < widget.previousStep,
            delayMs: i * 90,
          ),
        ],
      ],
    );
  }
}

class _Segment extends StatelessWidget {
  final double width;
  final bool filled;
  final bool startFilled;
  final int delayMs;
  const _Segment({
    required this.width,
    required this.filled,
    required this.delayMs,
    this.startFilled = false,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: width,
      height: 5,
      decoration: BoxDecoration(
        color: context.colors.track,
        borderRadius: BorderRadius.circular(3),
      ),
      alignment: Alignment.centerLeft,
      child: TweenAnimationBuilder<double>(
        tween: Tween<double>(begin: startFilled ? 1 : 0, end: filled ? 1 : 0),
        duration: Duration(milliseconds: 450 + delayMs),
        curve: Curves.easeOutCubic,
        builder: (context, t, _) => Container(
          width: width * t,
          height: 5,
          decoration: BoxDecoration(
            color: kBrandPink,
            borderRadius: BorderRadius.circular(3),
          ),
        ),
      ),
    );
  }
}