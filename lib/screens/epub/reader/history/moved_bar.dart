import 'dart:async';

import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import '../models/reader_settings.dart';
import '../reader_config.dart';

/// "You're back on page 88", with a way to take it back. Leaves by itself.
class MovedBar extends StatefulWidget {
  final int page; // starting at 1
  final ReaderPalette palette;
  final VoidCallback onUndo;
  final VoidCallback onGone;

  const MovedBar({
    super.key,
    required this.page,
    required this.palette,
    required this.onUndo,
    required this.onGone,
  });

  @override
  State<MovedBar> createState() => _MovedBarState();
}

class _MovedBarState extends State<MovedBar> {
  Timer? _timer;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    // with a screen reader on, it stays until the book is closed
    _timer?.cancel();
    if (!MediaQuery.accessibleNavigationOf(context)) {
      _timer = Timer(ReaderConfig.replyNoticeTime, widget.onGone);
    }
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final p = widget.palette;
    final dark = p.background.computeLuminance() < 0.2;
    return Semantics(
      liveRegion: true,
      container: true,
      child: Container(
        padding: const EdgeInsets.fromLTRB(16, 6, 8, 6),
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
        child: Row(
          children: [
            Expanded(
              child: Text(
                'You’re back on page ${widget.page}',
                style: GoogleFonts.figtree(fontSize: 14, color: p.text),
              ),
            ),
            TextButton(
              onPressed: widget.onUndo,
              style: TextButton.styleFrom(
                foregroundColor: p.accent(context),
                minimumSize: const Size(56, 44),
                textStyle: GoogleFonts.figtree(
                  fontSize: 14,
                  fontWeight: FontWeight.w700,
                ),
              ),
              child: const Text('Undo'),
            ),
          ],
        ),
      ),
    );
  }
}
