import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:deer_bookclub_app/widgets/theme/brand_colors.dart';
import 'package:deer_bookclub_app/widgets/theme/app_colors.dart';

/// Rounded option button (gender etc.): animated colours + press scale.
class SelectableChip extends StatefulWidget {
  final String label;
  final bool selected;
  final VoidCallback onTap;
  final double height;
  final double horizontalPadding;

  /// Outlined pink style for "More +"-type chips (when not selected).
  final bool accent;

  const SelectableChip({
    super.key,
    required this.label,
    required this.selected,
    required this.onTap,
    this.height = 44,
    this.horizontalPadding = 18,
    this.accent = false,
  });

  @override
  State<SelectableChip> createState() => _SelectableChipState();
}

class _SelectableChipState extends State<SelectableChip> {
  bool _pressed = false;

  void _set(bool v) {
    if (_pressed != v && mounted) setState(() => _pressed = v);
  }

  @override
  Widget build(BuildContext context) {
    final sel = widget.selected;
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTapDown: (_) => _set(true),
      onTapUp: (_) => _set(false),
      onTapCancel: () => _set(false),
      onTap: widget.onTap,
      child: AnimatedScale(
        scale: _pressed ? 0.95 : 1,
        duration: const Duration(milliseconds: 110),
        curve: Curves.easeOut,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 220),
          curve: Curves.easeOut,
          height: widget.height,
          padding: EdgeInsets.symmetric(horizontal: widget.horizontalPadding),
          decoration: BoxDecoration(
            color: sel ? kBrandPink : context.colors.paleFill,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(
              color: sel
                  ? context.colors.accent
                  : (widget.accent
                      ? context.colors.accent.withValues(alpha: 0.5)
                      : context.colors.fieldBorder),
              width: 1.1,
            ),
          ),
          // widthFactor: 1 => as wide as the text, but still centred vertically
          child: Center(
            widthFactor: 1,
            child: AnimatedDefaultTextStyle(
            duration: const Duration(milliseconds: 220),
            style: GoogleFonts.figtree(
              fontSize: 14,
              fontWeight: FontWeight.w500,
              color: sel
                  ? Colors.white
                  : (widget.accent ? context.colors.accent : context.colors.text),
            ),
              child: Text(widget.label),
            ),
          ),
        ),
      ),
    );
  }
}