import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:deer_bookclub_app/widgets/common/tap_target.dart';
import 'package:deer_bookclub_app/widgets/theme/brand_colors.dart';
import 'package:deer_bookclub_app/widgets/animations/reveal.dart';
import 'package:deer_bookclub_app/widgets/theme/app_colors.dart';

// Shared pieces live in widgets/ now; re-exported so auth_page.dart keeps working.
export 'package:deer_bookclub_app/widgets/theme/brand_colors.dart';
export 'package:deer_bookclub_app/widgets/animations/reveal.dart';
export 'package:deer_bookclub_app/widgets/animations/staggered_entrance.dart';
export 'package:deer_bookclub_app/widgets/buttons/animated_gradient_button.dart';

/// Kept for existing callers; see topLeftStackLayout in reveal.dart.
Widget authTopLeftLayout(Widget? current, List<Widget> previous) =>
    topLeftStackLayout(current, previous);

// ─────────────────────────────────────────────────────────────────────────────
// AuthTextField
//  - red border + message when `errorText != null`
//    (pass an EMPTY string to turn the border red without showing a message)
//  - green border when `success`
//  - soft glow on focus, eye icon for passwords
// ─────────────────────────────────────────────────────────────────────────────
class AuthTextField extends StatefulWidget {
  final String label;
  final String hint;
  final TextEditingController controller;
  final FocusNode focusNode;
  final TextInputType? keyboardType;
  final TextInputAction? textInputAction;
  final Iterable<String>? autofillHints;
  final bool isPassword;
  final String? errorText;
  final bool success;
  final Widget? footer;
  final ValueChanged<String>? onChanged;
  final ValueChanged<String>? onSubmitted;
  final List<TextInputFormatter>? inputFormatters;
  final double verticalPadding;

  const AuthTextField({
    super.key,
    required this.label,
    required this.hint,
    required this.controller,
    required this.focusNode,
    this.keyboardType,
    this.textInputAction,
    this.autofillHints,
    this.isPassword = false,
    this.errorText,
    this.success = false,
    this.footer,
    this.onChanged,
    this.onSubmitted,
    this.inputFormatters,
    this.verticalPadding = 15,
  });

  @override
  State<AuthTextField> createState() => _AuthTextFieldState();
}

class _AuthTextFieldState extends State<AuthTextField> {
  late bool _obscure = widget.isPassword;

  @override
  void initState() {
    super.initState();
    widget.focusNode.addListener(_onFocusChange);
  }

  @override
  void dispose() {
    widget.focusNode.removeListener(_onFocusChange);
    super.dispose();
  }

  void _onFocusChange() {
    if (mounted) setState(() {});
  }

  OutlineInputBorder _border(Color color, double width) => OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: BorderSide(color: color, width: width),
      );

  Widget _footerContent() {
    final msg = widget.errorText;
    if (msg != null && msg.isNotEmpty) {
      return SizedBox(
        key: ValueKey('err:$msg'),
        width: double.infinity,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(6, 6, 6, 0),
          child: Text(
            msg,
            style: GoogleFonts.figtree(fontSize: 12.5, color: context.colors.error),
          ),
        ),
      );
    }
    if (widget.footer != null) {
      return SizedBox(
        key: widget.footer!.key ?? const ValueKey('footer'),
        width: double.infinity,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(6, 6, 6, 0),
          child: widget.footer,
        ),
      );
    }
    return const SizedBox(key: ValueKey('none'), width: double.infinity);
  }

  @override
  Widget build(BuildContext context) {
    final hasError = widget.errorText != null;
    final focused = widget.focusNode.hasFocus;

    final accent = hasError
        ? context.colors.error
        : widget.success
            ? context.colors.success
            : context.colors.accent;
    final idleColor = hasError
        ? context.colors.error
        : widget.success
            ? context.colors.success
            : context.colors.fieldBorder;
    final labelColor = hasError
        ? context.colors.error
        : widget.success
            ? context.colors.success
            : focused
                ? context.colors.accent
                : context.colors.textHint;

    final labelStyle = GoogleFonts.figtree(fontSize: 14, color: labelColor);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        AnimatedContainer(
          duration: const Duration(milliseconds: 220),
          curve: Curves.easeOut,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(12),
            boxShadow: focused
                ? [
                    BoxShadow(
                      color: accent.withValues(alpha: 0.14),
                      blurRadius: 12,
                      offset: const Offset(0, 3),
                    ),
                  ]
                : const [],
          ),
          child: TextField(
            controller: widget.controller,
            focusNode: widget.focusNode,
            keyboardType: widget.keyboardType,
            textInputAction: widget.textInputAction,
            autofillHints: widget.autofillHints,
            obscureText: _obscure,
            autocorrect: false,
            enableSuggestions: false,
            textCapitalization: TextCapitalization.none,
            inputFormatters: widget.inputFormatters,
            onChanged: widget.onChanged,
            onSubmitted: widget.onSubmitted,
            cursorColor: context.colors.accent,
            style: GoogleFonts.breeSerif(fontSize: 15, color: context.colors.text),
            decoration: InputDecoration(
              labelText: widget.label,
              labelStyle: labelStyle,
              floatingLabelStyle: labelStyle,
              floatingLabelBehavior: FloatingLabelBehavior.always,
              hintText: widget.hint,
              hintStyle:
                  GoogleFonts.breeSerif(fontSize: 15, color: context.colors.textHint),
              filled: true,
              fillColor: context.colors.field,
              contentPadding:
                  EdgeInsets.symmetric(horizontal: 18, vertical: widget.verticalPadding),
              enabledBorder: _border(idleColor, 1.2),
              focusedBorder: _border(accent, 1.4),
              suffixIcon: widget.isPassword
                  ? IconButton(
                      onPressed: () => setState(() => _obscure = !_obscure),
                      icon: AnimatedSwitcher(
                        duration: const Duration(milliseconds: 200),
                        transitionBuilder: (child, anim) => FadeTransition(
                          opacity: anim,
                          child: ScaleTransition(scale: anim, child: child),
                        ),
                        child: Icon(
                          _obscure
                              ? Icons.visibility_off_outlined
                              : Icons.visibility_outlined,
                          key: ValueKey(_obscure),
                          size: 20,
                          color: focused ? context.colors.accent : context.colors.textHint,
                        ),
                      ),
                    )
                  : null,
            ),
          ),
        ),
        AnimatedSize(
          duration: const Duration(milliseconds: 220),
          curve: Curves.easeOut,
          alignment: Alignment.topCenter,
          child: AnimatedSwitcher(
            duration: const Duration(milliseconds: 200),
            layoutBuilder: authTopLeftLayout,
            child: _footerContent(),
          ),
        ),
      ],
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// Login / Register segmented selector with a sliding white pill
// ─────────────────────────────────────────────────────────────────────────────
class AuthTabSelector extends StatelessWidget {
  final bool isLogin;
  final ValueChanged<bool> onChanged;
  final double height;

  const AuthTabSelector({
    super.key,
    required this.isLogin,
    required this.onChanged,
    this.height = 52,
  });

  Widget _tab(BuildContext context, String label, bool selected, VoidCallback onTap) {
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: onTap,
      child: Center(
        child: AnimatedDefaultTextStyle(
          duration: const Duration(milliseconds: 220),
          style: GoogleFonts.figtree(
            fontSize: 15,
            fontWeight: FontWeight.w600,
            color: selected ? context.colors.accent : context.colors.textHint,
          ),
          child: Text(label),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      height: height,
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: context.colors.softFill,
        borderRadius: BorderRadius.circular(14),
      ),
      child: Stack(
        children: [
          AnimatedAlign(
            duration: const Duration(milliseconds: 300),
            curve: Curves.easeOutCubic,
            alignment:
                isLogin ? Alignment.centerLeft : Alignment.centerRight,
            child: FractionallySizedBox(
              widthFactor: 0.5,
              heightFactor: 1,
              child: DecoratedBox(
                decoration: BoxDecoration(
                  color: context.colors.card,
                  borderRadius: BorderRadius.circular(11),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.08),
                      blurRadius: 8,
                      offset: const Offset(0, 2),
                    ),
                  ],
                ),
              ),
            ),
          ),
          Positioned.fill(
            child: Row(
              children: [
                Expanded(child: _tab(context, 'Login', isLogin, () => onChanged(true))),
                Expanded(
                    child:
                        _tab(context, 'Register', !isLogin, () => onChanged(false))),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// Light grey social button (Google / Apple) with press animation
// ─────────────────────────────────────────────────────────────────────────────
class SocialAuthButton extends StatefulWidget {
  final Widget icon;
  final String label;
  final VoidCallback onPressed;
  final double height;

  const SocialAuthButton({
    super.key,
    required this.icon,
    required this.label,
    required this.onPressed,
    this.height = 50,
  });

  @override
  State<SocialAuthButton> createState() => _SocialAuthButtonState();
}

class _SocialAuthButtonState extends State<SocialAuthButton> {
  bool _pressed = false;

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
      onTap: widget.onPressed,
      child: AnimatedScale(
        scale: _pressed ? 0.96 : 1,
        duration: const Duration(milliseconds: 120),
        curve: Curves.easeOut,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 180),
          height: widget.height,
          decoration: BoxDecoration(
            color: _pressed ? context.pick(const Color(0xFFE0E5EA), const Color(0xFF4A4A4A)) : context.colors.softFill,
            borderRadius: BorderRadius.circular(12),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              widget.icon,
              const SizedBox(width: 8),
              Text(
                widget.label,
                style: GoogleFonts.figtree(
                  fontSize: 15,
                  fontWeight: FontWeight.w600,
                  color: context.colors.accent,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Multi-colour "G" without needing an asset. Swap for your SVG if you have one.
class GoogleGMark extends StatelessWidget {
  const GoogleGMark({super.key});

  @override
  Widget build(BuildContext context) {
    return ShaderMask(
      blendMode: BlendMode.srcIn,
      shaderCallback: (rect) => const SweepGradient(
        colors: [
          Color(0xFF4285F4), Color(0xFF4285F4),
          Color(0xFF34A853), Color(0xFF34A853),
          Color(0xFFFBBC05), Color(0xFFFBBC05),
          Color(0xFFEA4335), Color(0xFFEA4335),
          Color(0xFF4285F4), Color(0xFF4285F4),
        ],
        stops: [0, 0.10, 0.10, 0.35, 0.35, 0.55, 0.55, 0.90, 0.90, 1],
      ).createShader(rect),
      child: Text(
        'G',
        style: GoogleFonts.figtree(
          fontSize: 22,
          fontWeight: FontWeight.w800,
          color: Colors.white,
        ),
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// Checkbox with animated tick
// ─────────────────────────────────────────────────────────────────────────────
class AnimatedCheckRow extends StatelessWidget {
  final bool value;
  final String label;
  final ValueChanged<bool> onChanged;

  const AnimatedCheckRow({
    super.key,
    required this.value,
    required this.label,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    // The whole row (box + label + padding) is one 48px-high tap target.
    return TapTarget(
      minSize: 48,
      alignment: Alignment.centerLeft,
      onTap: () => onChanged(!value),
      child: Padding(
        padding: const EdgeInsets.only(right: 12),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            AnimatedContainer(
              duration: const Duration(milliseconds: 180),
              curve: Curves.easeOut,
              width: 20,
              height: 20,
              decoration: BoxDecoration(
                color: value ? kBrandPink : context.colors.field,
                borderRadius: BorderRadius.circular(5),
                border: Border.all(
                  color: value ? context.colors.textHint : context.colors.textHint,
                  width: 1.4,
                ),
              ),
              child: AnimatedScale(
                scale: value ? 1 : 0,
                duration: const Duration(milliseconds: 160),
                curve: Curves.easeOutBack,
                child: const Icon(Icons.check_rounded,
                    size: 15, color: Colors.white),
              ),
            ),
            const SizedBox(width: 8),
            Text(
              label,
              style: GoogleFonts.figtree(fontSize: 14, color: context.colors.text),
            ),
          ],
        ),
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// Username suggestion bubble (staggered fade + scale in)
// ─────────────────────────────────────────────────────────────────────────────
class SuggestionChip extends StatefulWidget {
  final String label;
  final int index;
  final VoidCallback onTap;

  const SuggestionChip({
    super.key,
    required this.label,
    required this.index,
    required this.onTap,
  });

  @override
  State<SuggestionChip> createState() => _SuggestionChipState();
}

class _SuggestionChipState extends State<SuggestionChip>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 450),
  )..forward();

  late final Animation<double> _anim = CurvedAnimation(
    parent: _controller,
    curve: Interval(
      (widget.index * 0.15).clamp(0.0, 0.45),
      ((widget.index * 0.15).clamp(0.0, 0.45)) + 0.55,
      curve: Curves.easeOutCubic,
    ),
  );

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return FadeTransition(
      opacity: _anim,
      child: ScaleTransition(
        scale: Tween<double>(begin: 0.85, end: 1).animate(_anim),
        child: Material(
          color: context.colors.pinkTint,
          shape: StadiumBorder(
            side: BorderSide(color: context.colors.accent.withValues(alpha: 0.25)),
          ),
          child: InkWell(
            customBorder: const StadiumBorder(),
            onTap: widget.onTap,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
              child: Text(
                widget.label,
                style: GoogleFonts.figtree(
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  color: context.colors.accent,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}