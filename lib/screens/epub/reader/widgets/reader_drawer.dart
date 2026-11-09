import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import '../bookmarks/bookmarks.dart';
import '../bookmarks/bookmarks_list.dart';
import '../models/reader_models.dart';
import '../models/reader_settings.dart';
import '../reader_config.dart';
import 'contents_drawer.dart';

class ReaderDrawer extends StatefulWidget {
  final ReaderPalette palette;
  final List<TocNode> toc;
  final List<ReaderPage> pages;
  final int currentPage;
  final List<ReaderBookmark> bookmarks;
  final void Function(int page) onOpenPage;
  final void Function(ReaderBookmark) onDeleteBookmark;

  const ReaderDrawer({
    super.key,
    required this.palette,
    required this.toc,
    required this.pages,
    required this.currentPage,
    required this.bookmarks,
    required this.onOpenPage,
    required this.onDeleteBookmark,
  });

  @override
  State<ReaderDrawer> createState() => _ReaderDrawerState();
}

class _ReaderDrawerState extends State<ReaderDrawer> {
  int _tab = 0;

  @override
  Widget build(BuildContext context) {
    final p = widget.palette;

    return Drawer(
      backgroundColor: p.bar,
      child: SafeArea(
        child: Column(
          children: [
            Row(
              children: [
                _tabButton(p, 'Chapters', 0),
                _tabButton(p, 'Bookmarks', 1),
              ],
            ),
            Divider(height: 1, color: p.track),
            Expanded(
              child: _tab == 0
                  ? ContentsList(
                      palette: p,
                      toc: widget.toc,
                      pages: widget.pages,
                      currentPage: widget.currentPage,
                      onOpenPage: widget.onOpenPage,
                    )
                  : BookmarksList(
                      palette: p,
                      bookmarks: widget.bookmarks,
                      pages: widget.pages,
                      onOpenPage: widget.onOpenPage,
                      onDelete: widget.onDeleteBookmark,
                    ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _tabButton(ReaderPalette p, String label, int index) {
    final selected = _tab == index;
    return Expanded(
      child: InkWell(
        onTap: () => setState(() => _tab = index),
        child: Padding(
          padding: const EdgeInsets.only(top: 18),
          child: Column(
            children: [
              Text(
                label,
                style: GoogleFonts.figtree(
                  fontSize: 15,
                  fontWeight: FontWeight.w600,
                  color: selected ? ReaderConfig.accent : p.text,
                ),
              ),
              const SizedBox(height: 8),
              Container(
                height: 3,
                width: 36,
                decoration: BoxDecoration(
                  color: selected ? ReaderConfig.accent : Colors.transparent,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}