import 'dart:math' as math;

import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';

import '../models/reader_settings.dart';
import 'highlight_colors.dart';
import 'highlights.dart';

class HighlightableText extends StatefulWidget {
  final String text;
  final int startChar; // where this text begins in the whole book
  final TextStyle style;
  final TextAlign align;
  final ReaderPalette palette;
  final List<ReaderHighlight> highlights; // already limited to this text
  final void Function(int start, int end, int colorIndex, String text)
      onHighlight;
  final void Function(ReaderHighlight) onTapHighlight;
  final VoidCallback onTap;
  final ValueChanged<bool> onSelectionActive;

  const HighlightableText({
    super.key,
    required this.text,
    required this.startChar,
    required this.style,
    required this.align,
    required this.palette,
    required this.highlights,
    required this.onHighlight,
    required this.onTapHighlight,
    required this.onTap,
    required this.onSelectionActive,
  });

  @override
  State<HighlightableText> createState() => _HighlightableTextState();
}

class _HighlightableTextState extends State<HighlightableText> {
  final List<TapGestureRecognizer> _recognizers = [];
  late TextSpan _span;

  @override
  void initState() {
    super.initState();
    _span = _buildSpan();
  }

  @override
  void didUpdateWidget(covariant HighlightableText old) {
    super.didUpdateWidget(old);
    final oldRecognizers = List<TapGestureRecognizer>.of(_recognizers);
    _recognizers.clear();
    _span = _buildSpan();
    for (final r in oldRecognizers) {
      r.dispose();
    }
  }

  @override
  void dispose() {
    for (final r in _recognizers) {
      r.dispose();
    }
    widget.onSelectionActive(false);
    super.dispose();
  }

  TextSpan _buildSpan() {
    final text = widget.text;
    final from = widget.startChar;

    // this paragraph's highlights, as positions inside its text
    final local = <({ReaderHighlight h, int s, int e})>[];
    for (final h in widget.highlights) {
      final s = math.max(0, h.start - from);
      final e = math.min(text.length, h.end - from);
      if (e > s) local.add((h: h, s: s, e: e));
    }
    local.sort((a, b) => a.s.compareTo(b.s));

    final children = <InlineSpan>[];
    int pos = 0;
    for (final item in local) {
      if (item.s < pos) continue; // safety: never overlap
      if (item.s > pos) {
        children.add(TextSpan(text: text.substring(pos, item.s)));
      }
      final rec = TapGestureRecognizer()
        ..onTap = () => widget.onTapHighlight(item.h);
      _recognizers.add(rec);
      children.add(TextSpan(
        text: text.substring(item.s, item.e),
        style: TextStyle(backgroundColor: highlightBackground(item.h.colorIndex)),
        recognizer: rec,
      ));
      pos = item.e;
    }
    if (pos < text.length) children.add(TextSpan(text: text.substring(pos)));

    return TextSpan(style: widget.style, children: children);
  }

  @override
  Widget build(BuildContext context) {
    return SelectableText.rich(
      _span,
      textAlign: widget.align,
      textScaler: TextScaler.noScaling,
      onTap: widget.onTap,
      onSelectionChanged: (selection, cause) {
        widget.onSelectionActive(!selection.isCollapsed);
      },
      contextMenuBuilder: _buildMenu,
    );
  }

  Widget _buildMenu(BuildContext context, EditableTextState state) {
    final anchors = state.contextMenuAnchors;
    final below = anchors.secondaryAnchor ?? anchors.primaryAnchor;
    final p = widget.palette;

    void pick(int colorIndex) {
      final sel = state.textEditingValue.selection;
      var a = math.min(sel.start, sel.end);
      var b = math.max(sel.start, sel.end);
      if (a < 0 || b <= a) return;

      // don't highlight the spaces at the edges
      while (a < b && widget.text[a].trim().isEmpty) {
        a++;
      }
      while (b > a && widget.text[b - 1].trim().isEmpty) {
        b--;
      }
      if (b <= a) return;

      state.hideToolbar();
      widget.onHighlight(
        widget.startChar + a,
        widget.startChar + b,
        colorIndex,
        widget.text.substring(a, b),
      );
    }

    return CustomSingleChildLayout(
      delegate: TextSelectionToolbarLayoutDelegate(
        anchorAbove: anchors.primaryAnchor - const Offset(0, 10),
        anchorBelow: below + const Offset(0, 10),
      ),
      child: Material(
        color: p.bar,
        elevation: 8,
        shadowColor: Colors.black,
        surfaceTintColor: Colors.transparent,
        borderRadius: BorderRadius.circular(16),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              HighlightColorRow(onPick: pick),
              const SizedBox(width: 4),
              Container(width: 1, height: 24, color: p.track),
              IconButton(
                icon: Icon(Icons.copy_rounded, color: p.text, size: 20),
                onPressed: () {
                  state.copySelection(SelectionChangedCause.toolbar);
                  state.hideToolbar();
                },
              ),
            ],
          ),
        ),
      ),
    );
  }
}