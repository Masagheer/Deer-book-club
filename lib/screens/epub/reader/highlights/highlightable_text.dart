import 'dart:math' as math;

import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';

import '../models/reader_settings.dart';
import '../reader_config.dart';
import 'highlight_colors.dart';
import 'highlights.dart';

class HighlightableText extends StatefulWidget {
  final String text;
  final int startChar; // where this text begins in the whole book
  final TextStyle style;
  final TextAlign align;
  final ReaderPalette palette;
  final List<ReaderHighlight> highlights; // already limited to this text
  final ({int start, int end})? searchHit; // the word you searched for
  final void Function(int start, int end, int colorIndex, String text)
      onHighlight;
  final void Function(int start, int end, String text) onAddNote;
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
    required this.searchHit,
    required this.onHighlight,
    required this.onAddNote,
    required this.onTapHighlight,
    required this.onTap,
    required this.onSelectionActive,
  });

  @override
  State<HighlightableText> createState() => _HighlightableTextState();
}

class _HighlightableTextState extends State<HighlightableText> {
  final List<TapGestureRecognizer> _recognizers = [];
  List<({ReaderHighlight h, int s, int e})> _local = [];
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
    _local = local;

    // the searched word, as a position inside this text
    int? hitS;
    int? hitE;
    final hit = widget.searchHit;
    if (hit != null) {
      final s = math.max(0, hit.start - from);
      final e = math.min(text.length, hit.end - from);
      if (e > s) {
        hitS = s;
        hitE = e;
      }
    }

    // cut the text wherever a highlight or the search hit starts / ends
    final cuts = <int>{0, text.length};
    for (final item in local) {
      cuts
        ..add(item.s)
        ..add(item.e);
    }
    if (hitS != null && hitE != null) {
      cuts
        ..add(hitS)
        ..add(hitE);
    }
    final points = cuts.toList()..sort();

    final children = <InlineSpan>[];
    for (int i = 0; i < points.length - 1; i++) {
      final a = points[i];
      final b = points[i + 1];
      if (b <= a) continue;

      ReaderHighlight? covering;
      for (final item in local) {
        if (item.s <= a && item.e >= b) {
          covering = item.h;
          break;
        }
      }
      final inHit = hitS != null && hitE != null && a >= hitS && b <= hitE;

      Color? bg;
      TapGestureRecognizer? rec;
      if (covering != null) {
        final target = covering;
        bg = highlightBackground(target.colorIndex);
        rec = TapGestureRecognizer()
          ..onTap = () => widget.onTapHighlight(target);
        _recognizers.add(rec);
      }
      if (inHit) bg = ReaderConfig.searchHit;

      children.add(TextSpan(
        text: text.substring(a, b),
        style: bg == null ? null : TextStyle(backgroundColor: bg),
        recognizer: rec,
      ));
    }

    return TextSpan(style: widget.style, children: children);
  }

  /// Where each note icon goes: level with the last line of its highlight.
  List<({double y, ReaderHighlight h})> _notePins(double width) {
    final withNotes = _local.where((x) => x.h.hasNote).toList();
    if (withNotes.isEmpty) return const [];

    final painter = TextPainter(
      text: _span,
      textAlign: widget.align,
      textDirection: TextDirection.ltr,
      textScaler: TextScaler.noScaling,
    )..layout(maxWidth: width);

    final out = <({double y, ReaderHighlight h})>[];
    for (final item in withNotes) {
      final boxes = painter.getBoxesForSelection(
        TextSelection(baseOffset: item.s, extentOffset: item.e),
      );
      if (boxes.isEmpty) continue;
      final b = boxes.last;
      out.add((y: (b.top + b.bottom) / 2 - 12, h: item.h));
    }
    painter.dispose();
    return out;
  }

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, box) {
        final double textWidth = box.maxWidth - ReaderConfig.noteGutter;
        final pins = _notePins(textWidth);

        return Stack(
          fit: StackFit.passthrough,
          clipBehavior: Clip.none,
          children: [
            Padding(
              padding: const EdgeInsets.only(right: ReaderConfig.noteGutter),
              child: SelectableText.rich(
                _span,
                textAlign: widget.align,
                textScaler: TextScaler.noScaling,
                onTap: widget.onTap,
                onSelectionChanged: (selection, cause) {
                  widget.onSelectionActive(!selection.isCollapsed);
                },
                contextMenuBuilder: _buildMenu,
              ),
            ),

            // the small note icons, in the margin to the right of the text
            for (final pin in pins)
              Positioned(
                right: 0,
                top: pin.y,
                child: GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onTap: () => widget.onTapHighlight(pin.h),
                  child: SizedBox(
                    width: ReaderConfig.noteGutter,
                    height: 24,
                    child: Center(
                      child: Container(
                        width: 16,
                        height: 16,
                        decoration: BoxDecoration(
                          color: kHighlightColors[
                              pin.h.colorIndex % kHighlightColors.length],
                          shape: BoxShape.circle,
                        ),
                        child: const Icon(
                          Icons.sticky_note_2_outlined,
                          size: 11,
                          color: Colors.white,
                        ),
                      ),
                    ),
                  ),
                ),
              ),
          ],
        );
      },
    );
  }

  /// The selected words, without the spaces at the edges.
  ({int a, int b})? _selectedRange(EditableTextState state) {
    final sel = state.textEditingValue.selection;
    var a = math.min(sel.start, sel.end);
    var b = math.max(sel.start, sel.end);
    if (a < 0 || b <= a) return null;

    while (a < b && widget.text[a].trim().isEmpty) {
      a++;
    }
    while (b > a && widget.text[b - 1].trim().isEmpty) {
      b--;
    }
    if (b <= a) return null;
    return (a: a, b: b);
  }

  Widget _buildMenu(BuildContext context, EditableTextState state) {
    final anchors = state.contextMenuAnchors;
    final below = anchors.secondaryAnchor ?? anchors.primaryAnchor;
    final p = widget.palette;

    void pick(int colorIndex) {
      final r = _selectedRange(state);
      if (r == null) return;
      state.hideToolbar();
      widget.onHighlight(
        widget.startChar + r.a,
        widget.startChar + r.b,
        colorIndex,
        widget.text.substring(r.a, r.b),
      );
    }

    void addNote() {
      final r = _selectedRange(state);
      if (r == null) return;
      state.hideToolbar();
      widget.onAddNote(
        widget.startChar + r.a,
        widget.startChar + r.b,
        widget.text.substring(r.a, r.b),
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
                icon: Icon(Icons.note_add_outlined, color: p.text, size: 20),
                onPressed: addNote,
              ),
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