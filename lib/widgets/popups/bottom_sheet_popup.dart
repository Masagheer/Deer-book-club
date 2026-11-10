import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:deer_bookclub_app/widgets/buttons/gradient_button.dart';

void SuccessBottomSheetPopup(
  BuildContext context, {
  required String title,
  required String paragraph,
  required String buttonText,
  required VoidCallback onPressed,
}) {
  showModalBottomSheet(
    context: context,
    isScrollControlled: true,
    isDismissible: false, // tapping the empty area does nothing
    enableDrag: false, // swiping down does nothing
    backgroundColor: Colors.transparent,
    builder: (context) {
      return PopScope(
        canPop: false, // blocks the Android back button / back gesture
        child: SafeArea(
          child: Container(
            height: MediaQuery.of(context).size.height * 0.45,
            width: double.infinity,
            decoration: const BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
            ),
            padding: const EdgeInsets.fromLTRB(20, 12, 20, 16),
            child: Column(
              children: [
                const Spacer(),

                const _AnimatedCheck(),
                const SizedBox(height: 20),

                Text(
                  title,
                  textAlign: TextAlign.center,
                  style: GoogleFonts.breeSerif(
                    fontSize: 28,
                    fontWeight: FontWeight.w500,
                  ),
                ),
                const SizedBox(height: 5),
                Text(
                  paragraph,
                  textAlign: TextAlign.center,
                  style: GoogleFonts.figtree(
                    fontSize: 16,
                    color: Colors.grey.shade600,
                    fontWeight: FontWeight.w500,
                  ),
                ),

                const SizedBox(height: 30),

                GradientButton(
                  label: buttonText,
                  onPressed: onPressed,
                ),

                const SizedBox(height: 14),
              ],
            ),
          ),
        ),
      );
    },
  );
}

// Circle pops in with a bounce, then the checkmark draws itself
class _AnimatedCheck extends StatelessWidget {
  const _AnimatedCheck();

  @override
  Widget build(BuildContext context) {
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: 1),
      duration: const Duration(milliseconds: 1000),
      builder: (context, t, _) {
        final circleT = Curves.elasticOut.transform((t / 0.5).clamp(0.0, 1.0));
        final checkT =
            Curves.easeOut.transform(((t - 0.4) / 0.6).clamp(0.0, 1.0));

        return Transform.scale(
          scale: circleT,
          child: SizedBox(
            width: 76,
            height: 76,
            child: CustomPaint(painter: _CheckPainter(checkT)),
          ),
        );
      },
    );
  }
}

class _CheckPainter extends CustomPainter {
  final double progress;
  _CheckPainter(this.progress);

  @override
  void paint(Canvas canvas, Size size) {
    // Filled circle
    canvas.drawCircle(
      size.center(Offset.zero),
      size.width / 2,
      Paint()..color = const Color(0xFFEC3E60),
    );

    // Checkmark path
    final path = Path()
      ..moveTo(size.width * 0.28, size.height * 0.52)
      ..lineTo(size.width * 0.44, size.height * 0.67)
      ..lineTo(size.width * 0.72, size.height * 0.36);

    final metric = path.computeMetrics().first;
    final partial = metric.extractPath(0, metric.length * progress);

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