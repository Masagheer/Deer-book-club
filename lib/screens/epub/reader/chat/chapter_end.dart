import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import '../models/reader_settings.dart';
import '../places/places_strip.dart';
import '../reader_config.dart';

/// Under the last words of a chapter: who is talking about it, and the way in.
/// What doesn't fit under the text is left out.
class ChapterEnd extends StatelessWidget {
  final ReaderPalette palette;
  final String name; // "chapter 13"
  final List<String?> faces;
  final String about;
  final String button;
  final VoidCallback onChat;
  final VoidCallback? onNext; // null after the last chapter

  const ChapterEnd({
    super.key,
    required this.palette,
    required this.name,
    required this.faces,
    required this.about,
    required this.button,
    required this.onChat,
    required this.onNext,
  });

  static double _scale(BuildContext context) =>
      MediaQuery.textScalerOf(context).scale(16) / 16;

  /// [room] is measured before the text is drawn, which can take a line or two
  /// more. With less room than this there is only [ChapterPill], in the footer.
  static bool fits(BuildContext context, double room) =>
      room >= 165 * _scale(context);

  @override
  Widget build(BuildContext context) =>
      LayoutBuilder(builder: (context, box) => _card(context, box.maxHeight));

  Widget _card(BuildContext context, double room) {
    final p = palette;
    final accent = p.accent(context);
    final scale = _scale(context);
    final whole = room >= (faces.isEmpty ? 290 : 345) * scale;
    final chat = SizedBox(
      width: double.infinity,
      child: FilledButton(
        onPressed: onChat,
        style: FilledButton.styleFrom(
          backgroundColor: accent,
          foregroundColor: Colors.white,
          minimumSize: const Size(0, 50),
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
          textStyle: GoogleFonts.figtree(
            fontSize: 16,
            fontWeight: FontWeight.w600,
          ),
        ),
        child: Text(button, textAlign: TextAlign.center),
      ),
    );
    return Padding(
      padding: const EdgeInsets.only(right: ReaderConfig.noteGutter),
      child: Align(
        alignment: whole ? const Alignment(0, -0.5) : Alignment.topCenter,
        child: FittedBox(
          fit: BoxFit.scaleDown,
          child: SizedBox(
            width:
                MediaQuery.sizeOf(context).width -
                ReaderConfig.leftPad -
                ReaderConfig.rightPad -
                ReaderConfig.noteGutter,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                SizedBox(height: whole ? 14 : 8),
                Divider(height: 1, color: p.track),
                SizedBox(height: whole ? 26 : 14),
                if (whole && faces.isNotEmpty) ...[
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      for (final (i, f) in faces.indexed)
                        Align(
                          widthFactor: i == faces.length - 1 ? 1 : 0.8,
                          child: PlaceFace(
                            avatar: f,
                            size: 48,
                            edge: p.background,
                          ),
                        ),
                    ],
                  ),
                  const SizedBox(height: 12),
                ],
                Text(
                  'You finished $name',
                  maxLines: whole ? 2 : 1,
                  overflow: TextOverflow.ellipsis,
                  textAlign: TextAlign.center,
                  style: GoogleFonts.breeSerif(
                    fontSize: whole ? 22 : 18,
                    color: p.text,
                  ),
                ),
                if (whole) ...[
                  const SizedBox(height: 6),
                  ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 280),
                    child: Text(
                      about,
                      maxLines: 3,
                      overflow: TextOverflow.ellipsis,
                      textAlign: TextAlign.center,
                      style: GoogleFonts.figtree(
                        fontSize: 15,
                        height: 1.4,
                        color: p.muted,
                      ),
                    ),
                  ),
                  const SizedBox(height: 20),
                ] else
                  const SizedBox(height: 10),
                chat,
                if (onNext != null && whole)
                  TextButton(
                    onPressed: onNext,
                    style: TextButton.styleFrom(
                      foregroundColor: p.text,
                      minimumSize: const Size(double.infinity, 48),
                      textStyle: GoogleFonts.figtree(
                        fontSize: 15,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    child: const Text('Next chapter'),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// The way into the chapter's chat when its last page is full of text.
class ChapterPill extends StatelessWidget {
  final ReaderPalette palette;
  final VoidCallback onTap;

  const ChapterPill({super.key, required this.palette, required this.onTap});

  @override
  Widget build(BuildContext context) => Semantics(
    button: true,
    child: GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: onTap,
      child: SizedBox(
        height: ReaderConfig.footerHeight,
        child: Center(
          widthFactor: 1,
          child: Container(
            constraints: const BoxConstraints(minHeight: 32),
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 4),
            decoration: BoxDecoration(
              color: palette.accent(context),
              borderRadius: BorderRadius.circular(18),
            ),
            child: Center(
              widthFactor: 1,
              heightFactor: 1,
              child: Text(
                'Chapter chat',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: GoogleFonts.figtree(
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  color: Colors.white,
                ),
              ),
            ),
          ),
        ),
      ),
    ),
  );
}
