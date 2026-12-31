import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import '../models/reader_settings.dart';
import '../reader_config.dart';

class ReaderTopBar extends StatelessWidget {
  final String title;
  final ReaderPalette palette;
  final bool bookmarked;
  final VoidCallback onBack;
  final VoidCallback? onBookmark;
  final VoidCallback? onSearch;
  final VoidCallback? onSettings;
  final VoidCallback? onChapters;

  const ReaderTopBar({
    super.key,
    required this.title,
    required this.palette,
    required this.bookmarked,
    required this.onBack,
    required this.onBookmark,
    required this.onSearch,
    required this.onSettings,
    required this.onChapters,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: palette.bar,
        boxShadow: const [
          BoxShadow(
            color: Color(0x33000000), // light shadow so the bar is visible
            blurRadius: 10,
            offset: Offset(0, 2),
          ),
        ],
      ),
      child: SafeArea(
        bottom: false,
        child: SizedBox(
          height: ReaderConfig.topBarHeight,
          child: Row(
            children: [
              const SizedBox(width: 4),
              IconButton(
                icon: Icon(Icons.arrow_back, color: palette.text),
                onPressed: onBack,
              ),
              Expanded(
                child: Text(
                  title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: GoogleFonts.breeSerif(
                    fontSize: 16,
                    color: palette.text,
                  ),
                ),
              ),
              IconButton(
                icon: Icon(Icons.search, color: palette.text),
                onPressed: onSearch,
              ),
              IconButton(
                icon: Icon(
                  bookmarked ? Icons.bookmark : Icons.bookmark_border,
                  color: bookmarked ? palette.accent(context) : palette.text,
                ),
                onPressed: onBookmark,
              ),
              IconButton(
                icon: Icon(Icons.text_fields_rounded, color: palette.text),
                onPressed: onSettings,
              ),
              IconButton(
                icon: Icon(Icons.menu_book_rounded, color: palette.text),
                onPressed: onChapters,
              ),
              const SizedBox(width: 4),
            ],
          ),
        ),
      ),
    );
  }
}