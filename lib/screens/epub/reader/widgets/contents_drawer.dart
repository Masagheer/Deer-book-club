import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import '../models/reader_models.dart';
import '../models/reader_settings.dart';
import '../reader_config.dart';
import '../services/paginator.dart';

/// The chapters list, as a tree with dropdowns.
class ContentsDrawer extends StatelessWidget {
  final ReaderPalette palette;
  final List<TocNode> toc;
  final List<ReaderPage> pages;
  final int currentPage;
  final void Function(int page) onOpenPage;

  const ContentsDrawer({
    super.key,
    required this.palette,
    required this.toc,
    required this.pages,
    required this.currentPage,
    required this.onOpenPage,
  });

  @override
  Widget build(BuildContext context) {
    // the entry the reader is currently inside
    TocNode? active;
    void walk(List<TocNode> nodes) {
      for (final n in nodes) {
        if (Paginator.pageForChar(pages, n.charOffset!) <= currentPage) {
          active = n;
        }
        walk(n.children);
      }
    }

    walk(toc);

    return Drawer(
      backgroundColor: palette.bar,
      child: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.all(20),
              child: Text(
                'Contents',
                style: GoogleFonts.breeSerif(
                  fontSize: 20,
                  color: palette.text,
                ),
              ),
            ),
            Expanded(
              child: ListView(
                children: [
                  for (final n in toc)
                    _TocTile(
                      palette: palette,
                      node: n,
                      depth: 0,
                      active: active,
                      pageOf: (node) =>
                          Paginator.pageForChar(pages, node.charOffset!),
                      onOpen: (node) => onOpenPage(
                        Paginator.pageForChar(pages, node.charOffset!),
                      ),
                    ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _TocTile extends StatefulWidget {
  final ReaderPalette palette;
  final TocNode node;
  final int depth;
  final TocNode? active;
  final int Function(TocNode) pageOf;
  final void Function(TocNode) onOpen;

  const _TocTile({
    required this.palette,
    required this.node,
    required this.depth,
    required this.active,
    required this.pageOf,
    required this.onOpen,
  });

  @override
  State<_TocTile> createState() => _TocTileState();
}

class _TocTileState extends State<_TocTile> {
  // start opened if the page you're reading is inside this entry
  late bool _open = _containsActive(widget.node);

  bool _containsActive(TocNode n) {
    final a = widget.active;
    if (a == null) return false;
    for (final c in n.children) {
      if (identical(c, a) || _containsActive(c)) return true;
    }
    return false;
  }

  @override
  Widget build(BuildContext context) {
    final p = widget.palette;
    final n = widget.node;
    final isActive = identical(n, widget.active);
    final hasKids = n.children.isNotEmpty;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        InkWell(
          onTap: () => widget.onOpen(n), // tap the row: go there
          child: Padding(
            padding: EdgeInsets.fromLTRB(20 + widget.depth * 20.0, 10, 4, 10),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        n.title,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: GoogleFonts.figtree(
                          fontSize: 15,
                          fontWeight: widget.depth == 0
                              ? FontWeight.w600
                              : FontWeight.w400,
                          color: isActive ? ReaderConfig.accent : p.text,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        'page ${widget.pageOf(n) + 1}',
                        style: GoogleFonts.figtree(
                          fontSize: 12,
                          color: p.muted,
                        ),
                      ),
                    ],
                  ),
                ),
                if (hasKids)
                  IconButton(
                    // tap the arrow: open / close the dropdown
                    icon: Icon(
                      _open ? Icons.expand_less : Icons.expand_more,
                      color: p.text,
                    ),
                    onPressed: () => setState(() => _open = !_open),
                  )
                else
                  const SizedBox(width: 48),
              ],
            ),
          ),
        ),
        if (hasKids && _open)
          for (final c in n.children)
            _TocTile(
              palette: p,
              node: c,
              depth: widget.depth + 1,
              active: widget.active,
              pageOf: widget.pageOf,
              onOpen: widget.onOpen,
            ),
      ],
    );
  }
}