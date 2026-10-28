import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import '../models/reader_settings.dart';
import '../reader_config.dart';

/// Opens the design popup under the top bar. [onChanged] fires on every
/// tweak so the page behind it updates live.
Future<void> showReaderSettings({
  required BuildContext context,
  required ReaderSettings initial,
  required ValueChanged<ReaderSettings> onChanged,
}) {
  return showGeneralDialog(
    context: context,
    barrierDismissible: true,
    barrierLabel: 'Close',
    barrierColor: Colors.transparent, // keep the page visible behind it
    transitionDuration: const Duration(milliseconds: 200),
    pageBuilder: (_, __, ___) =>
        _SettingsPopup(initial: initial, onChanged: onChanged),
    transitionBuilder: (_, anim, __, child) {
      final curved = CurvedAnimation(parent: anim, curve: Curves.easeOut);
      return FadeTransition(
        opacity: curved,
        child: SlideTransition(
          position: Tween<Offset>(
            begin: const Offset(0, -0.04),
            end: Offset.zero,
          ).animate(curved),
          child: child,
        ),
      );
    },
  );
}

class _SettingsPopup extends StatefulWidget {
  final ReaderSettings initial;
  final ValueChanged<ReaderSettings> onChanged;

  const _SettingsPopup({required this.initial, required this.onChanged});

  @override
  State<_SettingsPopup> createState() => _SettingsPopupState();
}

class _SettingsPopupState extends State<_SettingsPopup> {
  late ReaderSettings _s = widget.initial;
  int _tab = 0;

  void _update(ReaderSettings next) {
    setState(() => _s = next);
    widget.onChanged(next);
  }

  @override
  Widget build(BuildContext context) {
    final p = _s.palette;
    final double top =
        MediaQuery.of(context).padding.top + ReaderConfig.topBarHeight + 6;

    return Padding(
      padding: EdgeInsets.fromLTRB(12, top, 12, 0),
      child: Align(
        alignment: Alignment.topRight,
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 340),
          child: Material(
            color: p.bar,
            elevation: 8,
            shadowColor: Colors.black,
            surfaceTintColor: Colors.transparent,
            borderRadius: BorderRadius.circular(16),
            clipBehavior: Clip.antiAlias,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                _buildTabs(p),
                Divider(height: 1, color: p.track),
                _tab == 0 ? _buildTextTab(p) : _buildLightingTab(p),
              ],
            ),
          ),
        ),
      ),
    );
  }

  // ----------------------------------------------------------------
  // TABS
  // ----------------------------------------------------------------

  Widget _buildTabs(ReaderPalette p) {
    const names = ['Text', 'Lighting'];
    return Row(
      children: [
        for (int i = 0; i < names.length; i++)
          Expanded(
            child: InkWell(
              onTap: () => setState(() => _tab = i),
              child: Padding(
                padding: const EdgeInsets.only(top: 14),
                child: Column(
                  children: [
                    Text(
                      names[i],
                      style: GoogleFonts.figtree(
                        fontSize: 15,
                        fontWeight: FontWeight.w600,
                        color: _tab == i ? ReaderConfig.accent : p.text,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Container(
                      height: 3,
                      width: 36,
                      decoration: BoxDecoration(
                        color: _tab == i
                            ? ReaderConfig.accent
                            : Colors.transparent,
                        borderRadius: BorderRadius.circular(2),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
      ],
    );
  }

  // ----------------------------------------------------------------
  // TEXT TAB
  // ----------------------------------------------------------------

  Widget _buildTextTab(ReaderPalette p) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 12),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // fonts
          SizedBox(
            height: 92,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              itemCount: ReaderSettings.fonts.length,
              separatorBuilder: (_, __) => const SizedBox(width: 14),
              itemBuilder: (context, i) {
                final font = ReaderSettings.fonts[i];
                final selected = i == _s.fontIndex;
                return GestureDetector(
                  onTap: () => _update(_s.copyWith(fontIndex: i)),
                  child: Column(
                    children: [
                      Container(
                        width: 56,
                        height: 56,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: selected
                              ? ReaderConfig.accent
                              : Colors.transparent,
                          border: Border.all(
                            color: selected ? ReaderConfig.accent : p.track,
                            width: 1.5,
                          ),
                        ),
                        child: Center(
                          child: Text(
                            'A',
                            style: GoogleFonts.getFont(
                              font.family,
                              fontSize: 26,
                              color: selected ? Colors.white : p.text,
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        font.label,
                        style: GoogleFonts.figtree(
                          fontSize: 11,
                          color: p.text,
                        ),
                      ),
                    ],
                  ),
                );
              },
            ),
          ),
          const SizedBox(height: 14),

          // font size
          _stepper(
            p,
            minusIcon: Icons.text_decrease,
            plusIcon: Icons.text_increase,
            value: '${_s.fontPercent}%',
            onMinus: _s.fontPercent > 70
                ? () => _update(_s.copyWith(fontPercent: _s.fontPercent - 10))
                : null,
            onPlus: _s.fontPercent < 180
                ? () => _update(_s.copyWith(fontPercent: _s.fontPercent + 10))
                : null,
          ),
          const SizedBox(height: 10),

          // line spacing
          _stepper(
            p,
            minusIcon: Icons.density_small,
            plusIcon: Icons.density_large,
            value: '${_s.linePercent}%',
            onMinus: _s.linePercent > 80
                ? () => _update(_s.copyWith(linePercent: _s.linePercent - 10))
                : null,
            onPlus: _s.linePercent < 150
                ? () => _update(_s.copyWith(linePercent: _s.linePercent + 10))
                : null,
          ),
          const SizedBox(height: 10),

          // alignment
          Row(
            children: [
              Icon(
                _s.align == ReaderAlign.justify
                    ? Icons.format_align_justify
                    : Icons.format_align_left,
                color: p.text,
              ),
              const SizedBox(width: 14),
              Expanded(
                child: DropdownButtonHideUnderline(
                  child: DropdownButton<ReaderAlign>(
                    value: _s.align,
                    isExpanded: true,
                    dropdownColor: p.bar,
                    iconEnabledColor: p.text,
                    style: GoogleFonts.figtree(
                      fontSize: 15,
                      fontWeight: FontWeight.w600,
                      color: p.text,
                    ),
                    items: const [
                      DropdownMenuItem(
                        value: ReaderAlign.justify,
                        child: Text('Justified'),
                      ),
                      DropdownMenuItem(
                        value: ReaderAlign.left,
                        child: Text('Left aligned'),
                      ),
                    ],
                    onChanged: (v) {
                      if (v != null) _update(_s.copyWith(align: v));
                    },
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _stepper(
    ReaderPalette p, {
    required IconData minusIcon,
    required IconData plusIcon,
    required String value,
    required VoidCallback? onMinus,
    required VoidCallback? onPlus,
  }) {
    Widget button(IconData icon, VoidCallback? onTap) {
      final enabled = onTap != null;
      return Expanded(
        child: InkWell(
          borderRadius: BorderRadius.circular(10),
          onTap: onTap,
          child: Container(
            height: 46,
            decoration: BoxDecoration(
              border: Border.all(color: enabled ? p.muted : p.track),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(
              icon,
              color: enabled ? p.text : p.muted.withOpacity(0.4),
            ),
          ),
        ),
      );
    }

    return Row(
      children: [
        button(minusIcon, onMinus),
        SizedBox(
          width: 72,
          child: Center(
            child: Text(
              value,
              style: GoogleFonts.figtree(fontSize: 14, color: p.text),
            ),
          ),
        ),
        button(plusIcon, onPlus),
      ],
    );
  }

  // ----------------------------------------------------------------
  // LIGHTING TAB
  // ----------------------------------------------------------------

  Widget _buildLightingTab(ReaderPalette p) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 16),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Brightness',
            style: GoogleFonts.figtree(
              fontSize: 14,
              fontWeight: FontWeight.w600,
              color: p.text,
            ),
          ),
          Row(
            children: [
              Icon(Icons.brightness_low, color: p.muted, size: 20),
              Expanded(
                child: SliderTheme(
                  data: SliderTheme.of(context).copyWith(
                    trackHeight: 4,
                    activeTrackColor: ReaderConfig.accent,
                    inactiveTrackColor: p.track,
                    thumbColor: ReaderConfig.accent,
                    overlayColor: ReaderConfig.accent.withOpacity(0.12),
                  ),
                  child: Slider(
                    value: _s.brightness.clamp(0.3, 1.0),
                    min: 0.3,
                    max: 1.0,
                    onChanged: (v) => _update(_s.copyWith(brightness: v)),
                  ),
                ),
              ),
              Icon(Icons.brightness_high, color: p.text, size: 20),
            ],
          ),
          const SizedBox(height: 10),
          Text(
            'Viewing theme',
            style: GoogleFonts.figtree(
              fontSize: 14,
              fontWeight: FontWeight.w600,
              color: p.text,
            ),
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              for (final t in ReaderTheme.values)
                Expanded(
                  child: Padding(
                    padding: EdgeInsets.only(
                      right: t == ReaderTheme.dark ? 0 : 10,
                    ),
                    child: _themeSquare(p, t),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 18),
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Reading night light',
                      style: GoogleFonts.figtree(
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                        color: p.text,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      'Warmer colors, easier on the eyes',
                      style: GoogleFonts.figtree(
                        fontSize: 12,
                        color: p.muted,
                      ),
                    ),
                  ],
                ),
              ),
              Switch(
                value: _s.nightLight,
                activeColor: Colors.white,
                activeTrackColor: ReaderConfig.accent,
                onChanged: (v) => _update(_s.copyWith(nightLight: v)),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _themeSquare(ReaderPalette p, ReaderTheme t) {
    final selected = _s.theme == t;
    // preview with the same night light setting, so you see what you'll get
    final preview = ReaderSettings(theme: t, nightLight: _s.nightLight).palette;

    return GestureDetector(
      onTap: () => _update(_s.copyWith(theme: t)),
      child: Container(
        height: 56,
        decoration: BoxDecoration(
          color: preview.background,
          borderRadius: BorderRadius.circular(10),
          border: Border.all(
            color: selected ? ReaderConfig.accent : p.track,
            width: selected ? 2 : 1,
          ),
        ),
        child: Center(
          child: selected
              ? Icon(Icons.check, color: preview.text)
              : Text(
                  'Aa',
                  style: GoogleFonts.figtree(
                    fontSize: 16,
                    color: preview.text,
                  ),
                ),
        ),
      ),
    );
  }
}