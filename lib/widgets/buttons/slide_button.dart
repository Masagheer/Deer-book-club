import 'package:deer_bookclub_app/widgets/theme/app_colors.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

/// "Slide to continue": drag the round button to the right. A tap works too,
/// and it is a normal button for a screen reader.
class SlideButton extends StatefulWidget {
  final String label;

  /// What a screen reader says, since it can't slide.
  final String semanticLabel;

  /// Slid far enough, or tapped.
  final VoidCallback onDone;

  /// How far it is dragged, 0 to 1, for a page that moves along.
  final ValueChanged<double>? onSlide;

  /// Let go too early.
  final VoidCallback? onCancel;

  const SlideButton({
    super.key,
    required this.label,
    required this.semanticLabel,
    required this.onDone,
    this.onSlide,
    this.onCancel,
  });

  static const double height = 60;

  @override
  State<SlideButton> createState() => _SlideButtonState();
}

class _SlideButtonState extends State<SlideButton>
    with SingleTickerProviderStateMixin {
  static const _pad = 5.0;
  static const _thumb = SlideButton.height - 2 * _pad;

  late final _slid = AnimationController(
      vsync: this, duration: const Duration(milliseconds: 260));

  @override
  void dispose() {
    _slid.dispose();
    super.dispose();
  }

  void _letGo(double speed) {
    final done = _slid.value > .5 || (speed > 700 && _slid.value > .1);
    _slid.animateBack(0, curve: Curves.easeOut);
    done ? widget.onDone() : widget.onCancel?.call();
  }

  @override
  Widget build(BuildContext context) {
    final brand = context.colors.brand;
    return Semantics(
      button: true,
      label: widget.semanticLabel,
      onTap: widget.onDone,
      excludeSemantics: true,
      child: LayoutBuilder(builder: (context, box) {
        final way = box.maxWidth - _thumb - 2 * _pad;
        return GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: widget.onDone,
          onHorizontalDragStart: (_) => _slid.stop(),
          onHorizontalDragUpdate: (d) {
            _slid.value += d.delta.dx / way;
            widget.onSlide?.call(_slid.value);
          },
          onHorizontalDragEnd: (d) => _letGo(d.velocity.pixelsPerSecond.dx),
          onHorizontalDragCancel: () => _letGo(0),
          child: Container(
            height: SlideButton.height,
            decoration: BoxDecoration(
              color: const Color(0xFFFFFAF2),
              borderRadius: BorderRadius.circular(SlideButton.height / 2),
            ),
            child: AnimatedBuilder(
              animation: _slid,
              builder: (context, label) => Stack(
                alignment: Alignment.centerLeft,
                children: [
                  Positioned.fill(
                    left: _thumb + 12,
                    right: 16,
                    child: Opacity(
                      opacity: (1 - _slid.value * 1.7).clamp(0, 1),
                      child: label,
                    ),
                  ),
                  Positioned(
                    left: _pad,
                    child: Container(
                      width: _thumb + _slid.value * way,
                      height: _thumb,
                      alignment: Alignment.centerRight,
                      decoration: BoxDecoration(
                        color: brand,
                        borderRadius: BorderRadius.circular(_thumb / 2),
                      ),
                      child: const SizedBox(
                        width: _thumb,
                        child: Icon(Icons.arrow_forward_rounded,
                            color: Colors.white, size: 26),
                      ),
                    ),
                  ),
                ],
              ),
              child: Row(children: [
                Expanded(
                  child: Center(
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Text(
                        widget.label,
                        style: GoogleFonts.figtree(
                          fontSize: 16.5,
                          fontWeight: FontWeight.w600,
                          color: const Color(0xFF2B2430),
                        ),
                      ),
                    ),
                  ),
                ),
                for (final strength in const [.3, .6, 1.0])
                  Align(
                    widthFactor: .5,
                    child: Icon(Icons.chevron_right_rounded,
                        size: 22, color: brand.withValues(alpha: strength)),
                  ),
              ]),
            ),
          ),
        );
      }),
    );
  }
}
