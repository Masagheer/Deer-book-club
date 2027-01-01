import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import '../models/reader_models.dart';
import '../models/reader_settings.dart';
import '../places/places.dart';
import '../places/places_strip.dart';
import '../services/paginator.dart';

/// The chapters list, as a tree with dropdowns. Each chapter shows who is in
/// it, and a line at the bottom who is the furthest.
class ContentsList extends StatelessWidget {
  final ReaderPalette palette;
  final List<TocNode> toc;
  final List<ReaderPage> pages;
  final int currentPage;
  final void Function(int page) onOpenPage;
  final List<PlacedReader> everyone; // who have started, me included
  final VoidCallback? onPlaces;

  const ContentsList({
    super.key,
    required this.palette,
    required this.toc,
    required this.pages,
    required this.currentPage,
    required this.onOpenPage,
    this.everyone = const [],
    this.onPlaces,
  });

  @override
  Widget build(BuildContext context) {
    // the entry the reader is currently inside
    TocNode? entryAt(int page) {
      TocNode? found;
      void walk(List<TocNode> nodes) {
        for (final n in nodes) {
          if (Paginator.pageForChar(pages, n.charOffset!) <= page) found = n;
          walk(n.children);
        }
      }

      walk(toc);
      return found;
    }

    final active = entryAt(currentPage);
    final friends = [
      for (final r in everyone)
        if (!r.who.mine) r,
    ]..sort((a, b) => a.page!.compareTo(b.page!));
    final here = <TocNode, List<PlacedReader>>{};
    if (friends.isNotEmpty)
    for (final r in [...everyone.where((r) => r.who.mine), ...friends]) {
      final n = entryAt(r.page!);
      if (n != null) (here[n] ??= []).add(r);
    }

    final list = ListView(
      children: [
        for (final n in toc)
          _TocTile(
            palette: palette,
            node: n,
            depth: 0,
            active: active,
            here: here,
            pageOf: (node) => Paginator.pageForChar(pages, node.charOffset!),
            onOpen: (node) =>
                onOpenPage(Paginator.pageForChar(pages, node.charOffset!)),
          ),
      ],
    );
    if (friends.isEmpty) return list;

    final first = friends.last;
    final chapter = entryAt(first.page!)?.title.trim() ?? '';
    return Column(
      children: [
        Expanded(child: list),
        Divider(height: 1, color: palette.track),
        InkWell(
          onTap: onPlaces,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 12, 12, 12),
            child: Row(
              children: [
                PlaceFace(
                  avatar: first.who.avatar,
                  size: 32,
                  edge: palette.bar,
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    first.who.finished
                        ? '${first.who.name} has finished'
                        : first.page! > currentPage
                            ? '${first.who.name} is further on'
                                '${chapter.isEmpty ? '' : ', in $chapter'}'
                            : 'See where everyone is',
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style:
                        GoogleFonts.figtree(fontSize: 14, color: palette.text),
                  ),
                ),
                Icon(Icons.chevron_right, color: palette.muted),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

class _TocTile extends StatefulWidget {
  final ReaderPalette palette;
  final TocNode node;
  final int depth;
  final TocNode? active;
  final Map<TocNode, List<PlacedReader>> here;
  final int Function(TocNode) pageOf;
  final void Function(TocNode) onOpen;

  const _TocTile({
    required this.palette,
    required this.node,
    required this.depth,
    required this.active,
    required this.here,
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

  /// Who is in this entry; a closed one also counts what is [inside].
  List<PlacedReader> _here(TocNode n, {required bool inside}) => [
        ...?widget.here[n],
        if (inside)
          for (final c in n.children) ..._here(c, inside: true),
      ];

  /// "you're here with Noor", on the entry being read
  String _company(List<PlacedReader> here) {
    final friends = [
      for (final r in here)
        if (!r.who.mine) r.who.name,
    ];
    if (friends.isEmpty) return '';
    final more = friends.length - 1;
    return ' · you’re here with ${friends.first}'
        '${more == 0 ? '' : ' and $more more'}';
  }

  @override
  Widget build(BuildContext context) {
    final p = widget.palette;
    final n = widget.node;
    final isActive = identical(n, widget.active);
    final hasKids = n.children.isNotEmpty;
    final here = _here(n, inside: hasKids && !_open);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        InkWell(
          onTap: () => widget.onOpen(n), // tap the row: go there
          child: Ink(
            color: isActive ? p.accent(context).withOpacity(0.14) : null,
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
                          color: isActive ? p.accent(context) : p.text,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        'page ${widget.pageOf(n) + 1}'
                        '${isActive ? _company(here) : ''}',
                        style: GoogleFonts.figtree(
                          fontSize: 12,
                          color: p.muted,
                        ),
                      ),
                    ],
                  ),
                ),
                if (here.isNotEmpty) const SizedBox(width: 8),
                for (final (i, r) in here.take(3).indexed)
                  Align(
                    widthFactor: i == math.min(here.length, 3) - 1 ? 1 : 0.7,
                    heightFactor: 1,
                    child: PlaceFace(
                      avatar: r.who.avatar,
                      size: 30,
                      edge: p.bar,
                    ),
                  ),
                if (here.length > 3)
                  Text(
                    ' +${here.length - 3}',
                    style: GoogleFonts.figtree(fontSize: 12, color: p.muted),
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
                  SizedBox(width: here.isEmpty ? 48 : 16),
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
              here: widget.here,
              pageOf: widget.pageOf,
              onOpen: widget.onOpen,
            ),
      ],
    );
  }
}