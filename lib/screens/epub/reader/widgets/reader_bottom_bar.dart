import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import '../models/reader_settings.dart';
import '../reader_config.dart';

class ReaderBottomBar extends StatelessWidget {
  final ReaderPalette palette;
  final int currentPage;
  final int totalPages;
  final ValueChanged<int> onScrub;
  final VoidCallback onScrubStart;
  final VoidCallback onScrubEnd;

  const ReaderBottomBar({
    super.key,
    required this.palette,
    required this.currentPage,
    required this.totalPages,
    required this.onScrub,
    required this.onScrubStart,
    required this.onScrubEnd,
  });

  @override
  Widget build(BuildContext context) {
    final Color accent = palette.accent(context);

    return Container(
      decoration: BoxDecoration(
        color: palette.bar,
        boxShadow: const [
          BoxShadow(
            color: Color(0x33000000), // light shadow above the bar
            blurRadius: 10,
            offset: Offset(0, -2),
          ),
        ],
      ),
      child: SafeArea(
        top: false,
        child: SizedBox(
          height: ReaderConfig.bottomBarHeight,
          child: Row(
            children: [
              const SizedBox(width: 12),
              Expanded(
                child: SliderTheme(
                  data: SliderTheme.of(context).copyWith(
                    trackHeight: 3,
                    activeTrackColor: accent,
                    inactiveTrackColor: palette.track,
                    thumbColor: accent,
                    overlayColor: accent.withOpacity(0.12),
                    thumbShape: const RoundSliderThumbShape(
                      enabledThumbRadius: 8,
                    ),
                  ),
                  child: Slider(
                    value: currentPage.clamp(0, totalPages - 1).toDouble(),
                    min: 0,
                    max: math.max(1, totalPages - 1).toDouble(),
                    onChangeStart: (_) => onScrubStart(),
                    onChanged: (v) => onScrub(v.round()),
                    onChangeEnd: (_) => onScrubEnd(),
                  ),
                ),
              ),
              SizedBox(
                width: 76,
                child: Text(
                  '${currentPage + 1} / $totalPages',
                  textAlign: TextAlign.right,
                  style: GoogleFonts.figtree(
                    fontSize: 13,
                    color: palette.text,
                  ),
                ),
              ),
              const SizedBox(width: 20),
            ],
          ),
        ),
      ),
    );
  }
}