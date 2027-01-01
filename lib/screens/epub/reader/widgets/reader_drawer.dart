import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import '../bookmarks/bookmarks.dart';
import '../bookmarks/bookmarks_list.dart';
import '../highlights/highlights.dart';
import '../highlights/highlights_list.dart';
import '../history/history_list.dart';
import '../history/history_models.dart';
import '../models/reader_models.dart';
import '../models/reader_settings.dart';
import '../places/places.dart';
import 'contents_drawer.dart';

class ReaderDrawer extends StatefulWidget {
  final ReaderPalette palette;
  final List<TocNode> toc;
  final List<ReaderPage> pages;
  final int currentPage;
  final List<ReaderBookmark> bookmarks;
  final List<ReaderHighlight> highlights;
  final String Function(int page) sectionOf;
  final void Function(int page) onOpenPage;
  final void Function(ReaderBookmark) onDeleteBookmark;
  final void Function(ReaderHighlight) onDeleteHighlight;
  final List<PlacedReader> everyone;
  final VoidCallback? onPlaces;
  // my reading days; only club books have them
  final Future<BookHistory?> Function()? loadHistory;
  final void Function(BookHistory history, HistoryRow row)? onHistory;

  const ReaderDrawer({
    super.key,
    required this.palette,
    required this.toc,
    required this.pages,
    required this.currentPage,
    required this.bookmarks,
    required this.highlights,
    required this.sectionOf,
    required this.onOpenPage,
    required this.onDeleteBookmark,
    required this.onDeleteHighlight,
    this.everyone = const [],
    this.onPlaces,
    this.loadHistory,
    this.onHistory,
  });

  @override
  State<ReaderDrawer> createState() => _ReaderDrawerState();
}

class _ReaderDrawerState extends State<ReaderDrawer> {
  int _tab = 0;

  @override
  Widget build(BuildContext context) {
    final p = widget.palette;

    Widget body;
    switch (_tab) {
      case 0:
        body = ContentsList(
          palette: p,
          toc: widget.toc,
          pages: widget.pages,
          currentPage: widget.currentPage,
          onOpenPage: widget.onOpenPage,
          everyone: widget.everyone,
          onPlaces: widget.onPlaces,
        );
        break;
      case 1:
        body = BookmarksList(
          palette: p,
          bookmarks: widget.bookmarks,
          pages: widget.pages,
          onOpenPage: widget.onOpenPage,
          onDelete: widget.onDeleteBookmark,
        );
        break;
      case 3:
        body = HistoryList(
          palette: p,
          load: widget.loadHistory!,
          onOpen: widget.onHistory!,
        );
        break;
      default:
        body = HighlightsList(
          palette: p,
          highlights: widget.highlights,
          pages: widget.pages,
          sectionOf: widget.sectionOf,
          onOpenPage: widget.onOpenPage,
          onDelete: widget.onDeleteHighlight,
        );
    }

    return Drawer(
      width: MediaQuery.of(context).size.width * 0.9 > 420
          ? 420
          : MediaQuery.of(context).size.width * 0.9,
      backgroundColor: p.bar,
      child: SafeArea(
        left: false,
        right: false,
        child: Column(
          children: [
            Row(
              children: [
                _tabButton(p, 'Chapters', 0),
                _tabButton(p, 'Bookmarks', 1),
                _tabButton(p, 'Highlights', 2),
                if (widget.loadHistory != null) _tabButton(p, 'History', 3),
              ],
            ),
            Divider(height: 1, color: p.track),
            Expanded(child: body),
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
          padding: const EdgeInsets.fromLTRB(4, 18, 4, 0),
          child: Column(
            children: [
              FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(
                  label,
                  style: GoogleFonts.figtree(
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                    color: selected ? p.accent(context) : p.text,
                  ),
                ),
              ),
              const SizedBox(height: 8),
              Container(
                height: 3,
                width: 36,
                decoration: BoxDecoration(
                  color: selected ? p.accent(context) : Colors.transparent,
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