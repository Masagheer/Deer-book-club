import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:deer_bookclub_app/widgets/theme/app_colors.dart';

/// Plain text button ("Skip for now") with a soft press animation and a
/// 48px-high tap area.
class PressableTextButton extends StatefulWidget {
  final String label;
  final VoidCallback? onPressed;

  const PressableTextButton({
    super.key,
    required this.label,
    required this.onPressed,
  });

  @override
  State<PressableTextButton> createState() => _PressableTextButtonState();
}

class _PressableTextButtonState extends State<PressableTextButton> {
  bool _pressed = false;

  void _set(bool v) {
    if (_pressed != v && mounted) setState(() => _pressed = v);
  }

  @override
  Widget build(BuildContext context) {
    final enabled = widget.onPressed != null;
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTapDown: enabled ? (_) => _set(true) : null,
      onTapUp: (_) => _set(false),
      onTapCancel: () => _set(false),
      onTap: widget.onPressed,
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: 48, minWidth: 140),
        child: Center(
          child: AnimatedOpacity(
            opacity: !enabled ? 0.4 : (_pressed ? 0.5 : 1),
            duration: const Duration(milliseconds: 120),
            child: AnimatedScale(
              scale: _pressed ? 0.96 : 1,
              duration: const Duration(milliseconds: 120),
              child: Text(
                widget.label,
                style: GoogleFonts.figtree(
                  fontSize: 15,
                  fontWeight: FontWeight.w500,
                  color: context.colors.text,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}