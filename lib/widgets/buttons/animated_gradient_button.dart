import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:deer_bookclub_app/widgets/theme/brand_colors.dart';

/// Primary pink gradient button: press scale + gradient shift + loading spinner.
class AnimatedGradientButton extends StatefulWidget {
  final String label;
  final bool loading;
  final VoidCallback onPressed;
  final double height;

  /// false => dimmed and ignores taps (e.g. "pick at least 3").
  final bool enabled;

  const AnimatedGradientButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.loading = false,
    this.height = 50,
    this.enabled = true,
  });

  @override
  State<AnimatedGradientButton> createState() => _AnimatedGradientButtonState();
}

class _AnimatedGradientButtonState extends State<AnimatedGradientButton> {
  bool _pressed = false;

  static const _idle = LinearGradient(
    begin: Alignment.centerLeft,
    end: Alignment.centerRight,
    colors: [Color(0xFFE74265), Color(0xFFE74265), Color(0xFFFDD1D1)],
  );

  static const _down = LinearGradient(
    begin: Alignment(-1.0, 0),
    end: Alignment(1.5, 0),
    colors: [Color(0xFFC9294E), Color(0xFFE74265), Color(0xFFF9B3BF)],
  );

  void _set(bool v) {
    if (_pressed != v && mounted) setState(() => _pressed = v);
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTapDown: (_) => _set(true),
      onTapUp: (_) => _set(false),
      onTapCancel: () => _set(false),
      // ignore taps while loading → no duplicate submissions
      onTap: (widget.loading || !widget.enabled) ? null : widget.onPressed,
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
          height: widget.height,
          width: double.infinity,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(12),
            gradient: _pressed ? _down : _idle,
            boxShadow: [
              BoxShadow(
                color: kBrandPink.withValues(alpha: _pressed ? 0.10 : 0.25),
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
    );
  }
}

