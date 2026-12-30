import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:deer_bookclub_app/widgets/theme/brand_colors.dart';
import 'package:deer_bookclub_app/widgets/theme/app_colors.dart';

/// Short multi-line input (bio): grey fill, animated focus border + glow,
/// subtle live counter. Limit counts Unicode code points (same as Postgres
/// char_length), so emojis are safe.
class AnimatedTextArea extends StatefulWidget {
  final TextEditingController controller;
  final FocusNode focusNode;
  final String hint;
  final int maxLength;
  final double height;
  final ValueChanged<String>? onChanged;

  const AnimatedTextArea({
    super.key,
    required this.controller,
    required this.focusNode,
    required this.hint,
    required this.maxLength,
    this.height = 96,
    this.onChanged,
  });

  @override
  State<AnimatedTextArea> createState() => _AnimatedTextAreaState();
}

class _AnimatedTextAreaState extends State<AnimatedTextArea> {
  @override
  void initState() {
    super.initState();
    widget.focusNode.addListener(_onFocus);
  }

  @override
  void dispose() {
    widget.focusNode.removeListener(_onFocus);
    super.dispose();
  }

  void _onFocus() {
    if (mounted) setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    final focused = widget.focusNode.hasFocus;

    return AnimatedContainer(
      duration: const Duration(milliseconds: 220),
      curve: Curves.easeOut,
      height: widget.height,
      decoration: BoxDecoration(
        color: context.colors.paleFill,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: focused ? context.colors.accent : context.colors.fieldBorder,
          width: focused ? 1.4 : 1.1,
        ),
        boxShadow: focused
            ? [
                BoxShadow(
                  color: kBrandPink.withValues(alpha: 0.12),
                  blurRadius: 12,
                  offset: const Offset(0, 3),
                ),
              ]
            : const [],
      ),
      child: Stack(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 26),
            child: TextField(
              controller: widget.controller,
              focusNode: widget.focusNode,
              expands: true,
              maxLines: null,
              minLines: null,
              textAlignVertical: TextAlignVertical.top,
              keyboardType: TextInputType.text,
              textInputAction: TextInputAction.done,
              textCapitalization: TextCapitalization.sentences,
              cursorColor: context.colors.accent,
              onChanged: widget.onChanged,
              inputFormatters: [
                FilteringTextInputFormatter.deny(RegExp(r'[\r\n]')),
                _RuneLimitFormatter(widget.maxLength),
              ],
              style: GoogleFonts.figtree(fontSize: 14.5, color: context.colors.text),
              decoration: InputDecoration(
                isCollapsed: true,
                border: InputBorder.none,
                hintText: widget.hint,
                hintStyle:
                    GoogleFonts.figtree(fontSize: 14.5, color: context.colors.textHint),
              ),
            ),
          ),
          Positioned(
            right: 14,
            bottom: 8,
            child: ValueListenableBuilder<TextEditingValue>(
              valueListenable: widget.controller,
              builder: (context, value, _) {
                final count = value.text.runes.length;
                return AnimatedOpacity(
                  duration: const Duration(milliseconds: 200),
                  opacity: (focused || count > 0) ? 1 : 0,
                  child: Text(
                    '$count/${widget.maxLength}',
                    style: GoogleFonts.figtree(
                      fontSize: 11.5,
                      color: count >= widget.maxLength
                          ? context.colors.accent
                          : context.colors.textHint,
                    ),
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

class _RuneLimitFormatter extends TextInputFormatter {
  final int max;
  _RuneLimitFormatter(this.max);

  @override
  TextEditingValue formatEditUpdate(
      TextEditingValue oldValue, TextEditingValue newValue) {
    final runes = newValue.text.runes;
    if (runes.length <= max) return newValue;
    final cut = String.fromCharCodes(runes.take(max));
    return TextEditingValue(
      text: cut,
      selection: TextSelection.collapsed(offset: cut.length),
    );
  }
}