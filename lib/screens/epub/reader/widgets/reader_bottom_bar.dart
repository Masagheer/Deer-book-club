import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import '../models/reader_settings.dart';
import '../places/places.dart';
import '../places/places_strip.dart';
import '../reader_config.dart';

class ReaderBottomBar extends StatelessWidget {
  final ReaderPalette palette;
  final int currentPage;
  final int totalPages;
  final ValueChanged<int> onScrub;
  final VoidCallback onScrubStart;
  final VoidCallback onScrubEnd;
  final List<PlacedReader> friends; // who have started; empty = reading alone
  final VoidCallback? onPlaces;
  final Widget? chat; // its button

  const ReaderBottomBar({
    super.key,
    required this.palette,
    required this.currentPage,
    required this.totalPages,
    required this.onScrub,
    required this.onScrubStart,
    required this.onScrubEnd,
    this.friends = const [],
    this.onPlaces,
    this.chat,
  });

  static double heightFor({required bool friends, required bool chat}) =>
      friends
          ? ReaderConfig.placesBarHeight
          : chat
              ? ReaderConfig.chatBarHeight
              : ReaderConfig.bottomBarHeight;

  @override
  Widget build(BuildContext context) {
    final Color accent = palette.accent(context);

    final alone = friends.isEmpty;
    final Widget slider = SliderTheme(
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
                );
    final Widget number = Text(
                  '${currentPage + 1} / $totalPages',
                  textAlign: TextAlign.right,
                  style: GoogleFonts.figtree(
                    fontSize: 13,
                    color: palette.text,
                  ),
                );
    final row = Row(
            children: [
              const SizedBox(width: 12),
              Expanded(
                child: slider,
              ),
              SizedBox(
                width: 76,
                child: number,
              ),
              const SizedBox(width: 20),
            ],
          );
    // the slider's line starts this far from the edge of its own box
    const inset = 24.0;
    final Widget withClub = Padding(
      padding: const EdgeInsets.symmetric(horizontal: 4),
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(inset, 10, 16, 0),
            child: Row(
              children: [
                Expanded(
                  child: Align(alignment: Alignment.centerLeft, child: number),
                ),
                if (chat != null) chat!,
              ],
            ),
          ),
          const Spacer(),
          if (!alone)
            Semantics(
              button: true,
              label: 'Where everyone is',
              excludeSemantics: true,
              onTap: onPlaces,
              child: GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTap: onPlaces,
                child: PlacesStrip(
                  palette: palette,
                  friends: friends,
                  totalPages: totalPages,
                  inset: inset,
                ),
              ),
            ),
          SizedBox(height: 40, child: slider),
        ],
      ),
    );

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
          height: heightFor(friends: !alone, chat: chat != null),
          child: alone && chat == null ? row : withClub,
        ),
      ),
    );
  }
}