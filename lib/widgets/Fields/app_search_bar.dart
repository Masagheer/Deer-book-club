import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:google_fonts/google_fonts.dart';

import 'package:deer_bookclub_app/widgets/theme/brand_colors.dart';
import 'package:deer_bookclub_app/widgets/theme/app_colors.dart';

/// The one search bar design of the app. Every search field uses it, so a
/// change to the look belongs here.
///
/// [onChanged] fires on every keystroke, and with '' when the X is tapped.
/// Screens that search online wait a moment before asking the server.
class AppSearchBar extends StatelessWidget {
  final TextEditingController controller;
  final String placeholder;
  final ValueChanged<String> onChanged;
  final ValueChanged<String>? onSubmitted;
  final bool autofocus;

  /// Shown at the end while the field is empty, such as a filter button.
  final Widget? trailing;

  /// Only for the reader, whose pages can be dark or sepia.
  final Color? textColor;
  final Color? hintColor;

  const AppSearchBar({
    super.key,
    required this.controller,
    required this.placeholder,
    required this.onChanged,
    this.onSubmitted,
    this.autofocus = false,
    this.trailing,
    this.textColor,
    this.hintColor,
  });

  void _clear() {
    controller.clear();
    onChanged('');
  }

  @override
  Widget build(BuildContext context) {
    final text = textColor;
    return ValueListenableBuilder<TextEditingValue>(
      valueListenable: controller,
      builder: (context, value, field) {
        final active = value.text.isNotEmpty;
        return AnimatedContainer(
          duration: const Duration(milliseconds: 250),
          height: 48,
          padding: const EdgeInsets.symmetric(horizontal: 16),
          decoration: BoxDecoration(
            color: text == null
                ? context.pick(const Color(0x80ECF0F3), const Color(0xFF363636))
                : text.withValues(alpha: 0.06),
            borderRadius: BorderRadius.circular(10),
            border: Border.all(
              color: active
                  ? context.colors.accent
                  : (text ?? context.colors.text).withValues(alpha: 0.1),
              width: 1.2,
            ),
            boxShadow: [
              // On a see-through dark field the glow would fill the inside.
              if (active && text == null)
                BoxShadow(
                  color: kBrandPink.withValues(alpha: 0.15),
                  blurRadius: 2,
                  offset: const Offset(0, 3),
                ),
            ],
          ),
          child: Row(
            children: [
              SvgPicture.asset('assets/svgs/search.svg', width: 18),
              const SizedBox(width: 12),
              Expanded(child: field!),
              if (active)
                Semantics(
                  button: true,
                  label: 'Clear search',
                  child: GestureDetector(
                    behavior: HitTestBehavior.opaque,
                    onTap: _clear,
                    child: Padding(
                      padding:
                          EdgeInsets.symmetric(horizontal: 7, vertical: 10),
                      child: Icon(Icons.close, color: context.colors.accent),
                    ),
                  ),
                )
              else
                ?trailing,
            ],
          ),
        );
      },
      child: TextField(
        controller: controller,
        autofocus: autofocus,
        cursorColor: context.colors.accent,
        textInputAction: TextInputAction.search,
        style: GoogleFonts.figtree(fontSize: 15, color: text ?? context.colors.text),
        onChanged: onChanged,
        onSubmitted: onSubmitted,
        decoration: InputDecoration(
          hintText: placeholder,
          hintStyle: GoogleFonts.figtree(
            fontSize: 14,
            color: hintColor ?? context.colors.textFaint,
          ),
          border: InputBorder.none,
        ),
      ),
    );
  }
}
