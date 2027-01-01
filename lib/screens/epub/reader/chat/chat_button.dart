import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import '../models/reader_settings.dart';

/// Opens the chat, from above the page slider.
class ChatButton extends StatelessWidget {
  final ReaderPalette palette;
  final int unread;
  final VoidCallback onTap;

  const ChatButton({
    super.key,
    required this.palette,
    required this.unread,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final accent = palette.accent(context);
    return Semantics(
      button: true,
      label: unread == 0 ? 'Chat' : 'Chat, $unread new',
      excludeSemantics: true,
      onTap: onTap,
      child: Material(
        color: Color.alphaBlend(accent.withOpacity(0.14), palette.bar),
        borderRadius: BorderRadius.circular(22),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(22),
          child: Container(
            height: 44,
            padding: EdgeInsets.fromLTRB(16, 0, unread == 0 ? 16 : 9, 0),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(Icons.chat_bubble_outline, size: 19, color: accent),
                const SizedBox(width: 8),
                Text(
                  'Chat',
                  style: GoogleFonts.figtree(
                    fontSize: 15,
                    fontWeight: FontWeight.w600,
                    color: palette.text,
                  ),
                ),
                if (unread > 0) ...[
                  const SizedBox(width: 8),
                  Container(
                    height: 26,
                    constraints: const BoxConstraints(minWidth: 26),
                    padding: const EdgeInsets.symmetric(horizontal: 7),
                    decoration: BoxDecoration(
                      color: accent,
                      borderRadius: BorderRadius.circular(13),
                    ),
                    child: Center(
                      widthFactor: 1,
                      child: Text(
                        unread > 99 ? '99+' : '$unread',
                        textScaler: TextScaler.noScaling,
                        style: GoogleFonts.figtree(
                          fontSize: 13,
                          fontWeight: FontWeight.w700,
                          color: Colors.white,
                        ),
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}
