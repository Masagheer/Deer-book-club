import 'package:deer_bookclub_app/widgets/theme/app_colors.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

/// The ONE long pink button, used at the end of every page and popup.
/// Every one is [height] tall, so don't build another with its own size: use
/// this one, or MiniGradientButton for the small button inside a card.
class GradientButton extends StatefulWidget {
  final String label;
  final bool loading;
  final VoidCallback onPressed;
  static const double height = 50;

  /// false => dimmed and ignores taps (e.g. "pick at least 3").
  final bool enabled;

  const GradientButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.loading = false,
    this.enabled = true,
  });

  @override
  State<GradientButton> createState() => _GradientButtonState();
}

class _GradientButtonState extends State<GradientButton> {
  bool _pressed = false;

  LinearGradient _idle(AppColors c) => LinearGradient(
    begin: Alignment.centerLeft,
    end: Alignment.centerRight,
    colors: [c.brand, c.brand, c.tone(const Color(0xFFFDD1D1))],
  );

  LinearGradient _down(AppColors c) => LinearGradient(
    begin: Alignment(-1.0, 0),
    end: Alignment(1.5, 0),
    colors: [
          c.tone(const Color(0xFFC9294E)),
          c.brand,
          c.tone(const Color(0xFFF9B3BF)),
        ],
  );

  void _set(bool v) {
    if (_pressed != v && mounted) setState(() => _pressed = v);
  }

  @override
  Widget build(BuildContext context) {
    final active = widget.enabled && !widget.loading;
    return Semantics(
      button: true,
      enabled: active,
      child: GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTapDown: (_) => _set(true),
      onTapUp: (_) => _set(false),
      onTapCancel: () => _set(false),
      // ignore taps while loading → no duplicate submissions
      onTap: active ? widget.onPressed : null,
      child: AnimatedOpacity(
        opacity: widget.enabled ? 1 : 0.45,
        duration: const Duration(milliseconds: 200),
        child: AnimatedScale(
        scale: _pressed ? 0.97 : 1,
        duration: const Duration(milliseconds: 120),
        curve: Curves.easeOut,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 240),
          curve: Curves.easeOut,
          height: GradientButton.height,
          width: double.infinity,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(12),
            gradient: _pressed ? _down(context.colors) : _idle(context.colors),
            boxShadow: [
              BoxShadow(
                color: context.colors.brand.withValues(alpha: _pressed ? 0.10 : 0.25),
                blurRadius: _pressed ? 6 : 14,
                offset: Offset(0, _pressed ? 2 : 6),
              ),
            ],
          ),
          child: AnimatedSwitcher(
            duration: const Duration(milliseconds: 200),
            transitionBuilder: (child, anim) => FadeTransition(
              opacity: anim,
              child: ScaleTransition(scale: anim, child: child),
            ),
            child: widget.loading
                ? const SizedBox(
                    key: ValueKey('loading'),
                    width: 20,
                    height: 20,
                    child: CircularProgressIndicator(
                      strokeWidth: 2.4,
                      color: Colors.white,
                    ),
                  )
                : Text(
                    widget.label,
                    key: ValueKey(widget.label),
                    textAlign: TextAlign.center,
                    style: GoogleFonts.figtree(
                      fontSize: 15,
                      color: Colors.white,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
          ),
        ),
      ),
      ),
      ),
    );
  }
}
