import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import '../models/reader_settings.dart';

/// A sheet over the book in the look of the comments: a title, a close
/// button, and [child] below. [height] is a part of the screen.
Future<T?> showReaderSheet<T>({
  required BuildContext context,
  required ReaderPalette palette,
  required String title,
  required Widget child,
  double height = 0.82,
}) {
  final p = palette;
  return showModalBottomSheet<T>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    builder: (context) => Container(
      height: MediaQuery.sizeOf(context).height * height,
      decoration: BoxDecoration(
        color: p.bar,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(22)),
      ),
      child: Column(
        children: [
          const SizedBox(height: 8),
          Container(
            width: 40,
            height: 4,
            decoration: BoxDecoration(
              color: p.track,
              borderRadius: BorderRadius.circular(2),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 12, 8, 4),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    title,
                    style: GoogleFonts.breeSerif(fontSize: 22, color: p.text),
                  ),
                ),
                IconButton(
                  tooltip: 'Close',
                  icon: Icon(Icons.close, color: p.muted),
                  onPressed: () => Navigator.pop(context),
                ),
              ],
            ),
          ),
          Divider(height: 1, color: p.track),
          Expanded(
            child: Material(
              type: MaterialType.transparency,
              child: SafeArea(top: false, child: child),
            ),
          ),
        ],
      ),
    ),
  );
}
