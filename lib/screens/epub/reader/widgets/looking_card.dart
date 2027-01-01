import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import '../models/reader_settings.dart';

/// Shown after a jump past what has been read (the slider, a chapter, a
/// search): looking around doesn't move your place, unless you say so.
class LookingCard extends StatelessWidget {
  final int place; // the page you are really on, starting at 1
  final bool atEnd; // looking at the last page
  final ReaderPalette palette;
  final VoidCallback onBack;
  final VoidCallback onReadHere;

  const LookingCard({
    super.key,
    required this.place,
    required this.atEnd,
    required this.palette,
    required this.onBack,
    required this.onReadHere,
  });

  @override
  Widget build(BuildContext context) {
    final p = palette;
    final dark = p.background.computeLuminance() < 0.2;
    final shape = RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(12),
    );
    final label = GoogleFonts.figtree(
      fontSize: 14,
      fontWeight: FontWeight.w600,
    );
    final back = FilledButton(
      onPressed: onBack,
      style: FilledButton.styleFrom(
        backgroundColor: p.accent(context),
        foregroundColor: Colors.white,
        minimumSize: const Size(0, 46),
        padding: const EdgeInsets.symmetric(horizontal: 8),
        shape: shape,
        textStyle: label,
      ),
      child: Text('Back to page $place', textAlign: TextAlign.center),
    );
    final read = OutlinedButton(
      onPressed: onReadHere,
      style: OutlinedButton.styleFrom(
        foregroundColor: p.text,
        side: BorderSide(color: p.muted),
        minimumSize: const Size(0, 46),
        padding: const EdgeInsets.symmetric(horizontal: 8),
        shape: shape,
        textStyle: label,
      ),
      child: const Text('I’ve read up to here', textAlign: TextAlign.center),
    );
    // with large letters the buttons go under each other
    final large = MediaQuery.textScalerOf(context).scale(14) > 18;

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: dark ? Color.lerp(p.bar, p.text, 0.07) : p.bar,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: p.track),
        boxShadow: const [
          BoxShadow(
            color: Colors.black38,
            blurRadius: 24,
            offset: Offset(0, 8),
          ),
        ],
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            'Just looking? Your place is still page $place.',
            style: GoogleFonts.figtree(
              fontSize: 15,
              fontWeight: FontWeight.w600,
              color: p.text,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            atEnd
                ? 'This doesn’t count as finished.'
                : 'This doesn’t count as read.',
            style: GoogleFonts.figtree(
              fontSize: 13,
              color: p.text.withOpacity(0.75),
            ),
          ),
          const SizedBox(height: 14),
          if (large) ...[
            back,
            const SizedBox(height: 10),
            read,
          ] else
            Row(
              children: [
                Expanded(child: back),
                const SizedBox(width: 10),
                Expanded(child: read),
              ],
            ),
        ],
      ),
    );
  }
}
