import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:deer_bookclub_app/widgets/buttons/custom_radio.dart';
import 'package:deer_bookclub_app/widgets/theme/app_colors.dart';

/// Rounded square with an icon, used at the start of option rows.
class IconTile extends StatelessWidget {
  final IconData icon;
  final Color? background; // the soft pink when null
  final Color? foreground;
  final double size;
  const IconTile({
    super.key,
    required this.icon,
    this.background,
    this.foreground,
    this.size = 48,
  });

  @override
  Widget build(BuildContext context) => Container(
        width: size,
        height: size,
        decoration: BoxDecoration(
          color: background ?? context.colors.pinkTint,
          borderRadius: BorderRadius.circular(size * 0.27),
        ),
        child: Icon(icon,
            color: foreground ?? context.colors.accent, size: size * 0.48),
      );
}

/// Big tappable row: icon, title, one line of text and a chevron, or a radio
/// button when [selected] is given.
class OptionCard extends StatefulWidget {
  final Widget leading;
  final String title;
  final String subtitle;
  final VoidCallback onTap;
  final bool? selected;

  const OptionCard({
    super.key,
    required this.leading,
    required this.title,
    required this.subtitle,
    required this.onTap,
    this.selected,
  });

  @override
  State<OptionCard> createState() => _OptionCardState();
}

class _OptionCardState extends State<OptionCard> {
  bool _pressed = false;

  void _set(bool v) {
    if (_pressed != v && mounted) setState(() => _pressed = v);
  }

  @override
  Widget build(BuildContext context) {
    final selected = widget.selected;
    final on = selected == true;
    return Semantics(
      button: true,
      selected: selected,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTapDown: (_) => _set(true),
        onTapUp: (_) => _set(false),
        onTapCancel: () => _set(false),
        onTap: widget.onTap,
        child: AnimatedScale(
          scale: _pressed ? 0.98 : 1,
          duration: const Duration(milliseconds: 110),
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 220),
            curve: Curves.easeOut,
            width: double.infinity,
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: on || _pressed ? context.colors.pinkTint : context.colors.card,
              borderRadius: BorderRadius.circular(18),
              border: Border.all(
                  color: on ? context.colors.accent : context.colors.fieldBorder, width: 1.2),
            ),
            child: Row(
              children: [
                widget.leading,
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(widget.title,
                          style: GoogleFonts.breeSerif(fontSize: 17)),
                      const SizedBox(height: 2),
                      Text(
                        widget.subtitle,
                        style: GoogleFonts.figtree(
                            fontSize: 13.5,
                            height: 1.3,
                            color: context.colors.textSoft),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 10),
                if (selected == null)
                  Icon(Icons.chevron_right_rounded,
                      color: context.colors.textHint, size: 24)
                else
                  CustomRadio(onTap: widget.onTap, selected: selected, size: 22),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Soft pink box with an icon and a short explanation.
class InfoNote extends StatelessWidget {
  final IconData icon;
  final String title;
  final String body;
  const InfoNote({
    super.key,
    required this.icon,
    required this.title,
    required this.body,
  });

  @override
  Widget build(BuildContext context) => Container(
        width: double.infinity,
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: context.colors.pinkTint,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: context.colors.pinkTintBorder),
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(icon, color: context.colors.accent, size: 20),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title,
                      style: GoogleFonts.figtree(
                          fontSize: 14, fontWeight: FontWeight.w600)),
                  const SizedBox(height: 3),
                  Text(body,
                      style: GoogleFonts.figtree(
                          fontSize: 13,
                          height: 1.4,
                          color: context.colors.textSoft)),
                ],
              ),
            ),
          ],
        ),
      );
}
