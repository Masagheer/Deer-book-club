import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import '../reader_config.dart';

class ReaderTopBar extends StatelessWidget {
  final String title;
  final VoidCallback onBack;
  final VoidCallback? onChapters;

  const ReaderTopBar({
    super.key,
    required this.title,
    required this.onBack,
    required this.onChapters,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: const BoxDecoration(
        color: ReaderConfig.pageColor,
        boxShadow: [
          BoxShadow(
            color: Color(0x1F000000), // light shadow so the bar is visible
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
                icon: const Icon(Icons.arrow_back, color: Colors.black),
                onPressed: onBack,
              ),
              Expanded(
                child: Text(
                  title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: GoogleFonts.breeSerif(
                    fontSize: 16,
                    color: Colors.black,
                  ),
                ),
              ),
              IconButton(
                icon: const Icon(Icons.menu_book_rounded, color: Colors.black),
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