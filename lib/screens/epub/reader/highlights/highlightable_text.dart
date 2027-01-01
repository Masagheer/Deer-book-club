import 'dart:math' as math;
// import 'dart:nativewrappers/_internal/vm/lib/ffi_allocation_patch.dart';

import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';

import '../comments/comment_models.dart';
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
  final List<CommentThread> threads; // already limited to this text
  final ({int start, int end})? searchHit; // the word you searched for
  final void Function(int start, int end, int colorIndex, String text)
      onHighlight;
  final void Function(int start, int end, String text) onAddNote;
  final void Function(int start, int end, String text)? onComment;
  final void Function(ReaderHighlight) onTapHighlight;
  final void Function(CommentThread) onTapThread;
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
    required this.threads,
    required this.searchHit,
    required this.onHighlight,
    required this.onAddNote,
    required this.onComment,
    required this.onTapHighlight,
    required this.onTapThread,
    required this.onTap,
    required this.onSelectionActive,
  });

  @override
  State<HighlightableText> createState() => _HighlightableTextState();
}

class _HighlightableTextState extends State<HighlightableText> {
  final List<TapGestureRecognizer> _recognizers = [];
  List<({ReaderHighlight h, int s, int e})> _local = [];
  List<({CommentThread t, int s, int e})> _threadLocal = [];
  late TextSpan _span;

  @override
  void initState() {
    super.initState();
    _renewSpan();
  }

  @override
  void didUpdateWidget(covariant HighlightableText old) {
    super.didUpdateWidget(old);
    _renewSpan();
  }

  void _renewSpan() {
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

    // commented passages, the same way
    final tLocal = <({CommentThread t, int s, int e})>[];
    for (final t in widget.threads) {
      final s = math.max(0, t.start - from);
      final e = math.min(text.length, t.end - from);
      if (e > s) tLocal.add((t: t, s: s, e: e));
    }
    tLocal.sort((a, b) => a.s.compareTo(b.s));
    _threadLocal = tLocal;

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

    // cut the text wherever a highlight or search hit starts / ends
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

  /// Where the margin icons go: level with the last line of their passage.
  /// And where the lines beside commented passages start and end.
  ({
    List<({double y, ReaderHighlight h})> notes,
    List<({double y, CommentThread t})> chats,
    List<({double top, double bottom})> bars,
  }) _pins(double width) {
    final withNotes = _local.where((x) => x.h.hasNote).toList();
    if (withNotes.isEmpty && _threadLocal.isEmpty) {
      return (notes: const [], chats: const [], bars: const []);
    }

    final painter = TextPainter(
      text: _span,
      textAlign: widget.align,
      textDirection: TextDirection.ltr,
      textScaler: TextScaler.noScaling,
    )..layout(maxWidth: width);

    double? yFor(int s, int e) {
      final boxes = painter.getBoxesForSelection(
        TextSelection(baseOffset: s, extentOffset: e),
      );
      if (boxes.isEmpty) return null;
      final b = boxes.last;
      return (b.top + b.bottom) / 2 - 12;
    }

    final used = <double>[];
    final notes = <({double y, ReaderHighlight h})>[];
    for (final item in withNotes) {
      final y = yFor(item.s, item.e);
      if (y == null) continue;
      notes.add((y: y, h: item.h));
      used.add(y);
    }

    // chat icons step down if they would land on another icon
    // final chats = <({double y, CommentThread t})>[];
    // for (final item in _threadLocal) {
    //   var y = yFor(item.s, item.e);
    //   if (y == null) continue;
    //   while (used.any((u) => (u - y!).abs() < 20)) {
    //     y += 22;
    //   }
    //   used.add(y!);
    //   chats.add((y: y, t: item.t));
    // }

    // chat icons step down if they would land on another icon
    final chats = <({double y, CommentThread t})>[];

    for (final item in _threadLocal) {
      final initialY = yFor(item.s, item.e);

      if (initialY == null) continue;

      var y = initialY;

      while (used.any((u) => (u - y).abs() < 20)) {
        y += 22;
      }

      used.add(y);

      chats.add((y: y, t: item.t));
    }

    // comments that share a line of text share one bar
    final spans = <({double top, double bottom})>[];
    for (final item in _threadLocal) {
      final boxes = painter.getBoxesForSelection(
        TextSelection(baseOffset: item.s, extentOffset: item.e),
      );
      if (boxes.isEmpty) continue;
      spans.add((
        top: boxes.map((b) => b.top).reduce(math.min),
        bottom: boxes.map((b) => b.bottom).reduce(math.max),
      ));
    }
    spans.sort((a, b) => a.top.compareTo(b.top));
    final bars = <({double top, double bottom})>[];
    for (final span in spans) {
      if (bars.isNotEmpty && span.top < bars.last.bottom) {
        final last = bars.removeLast();
        bars.add((
          top: last.top,
          bottom: math.max(last.bottom, span.bottom),
        ));
      } else {
        bars.add(span);
      }
    }

    painter.dispose();
    return (notes: notes, chats: chats, bars: bars);
  }

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, box) {
        final double textWidth = box.maxWidth - ReaderConfig.noteGutter;
        final pins = _pins(textWidth);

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

            // a thin line in the left margin, beside commented passages
            for (final bar in pins.bars)
              Positioned(
                left: -ReaderConfig.commentBarGap,
                top: bar.top,
                width: ReaderConfig.commentBarWidth,
                height: bar.bottom - bar.top,
                child: IgnorePointer(
                  child: DecoratedBox(
                    key: const ValueKey('comment-bar'),
                    decoration: BoxDecoration(
                      color: widget.palette.accent(context).withOpacity(0.6),
                      borderRadius: BorderRadius.circular(2),
                    ),
                  ),
                ),
              ),

            // note icons, in the margin to the right of the text
            for (final pin in pins.notes)
              Positioned(
                right: 0,
                top: pin.y - 8,
                child: GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onTap: () => widget.onTapHighlight(pin.h),
                  // big invisible tap area, much larger than the icon
                  child: SizedBox(
                    width: 36,
                    height: 40,
                    child: Align(
                      alignment: Alignment.centerRight,
                      child: Container(
                        width: 18,
                        height: 18,
                        margin: const EdgeInsets.only(right: 0),
                        decoration: BoxDecoration(
                          color: kHighlightColors[
                              pin.h.colorIndex % kHighlightColors.length],
                          shape: BoxShape.circle,
                        ),
                        child: const Icon(
                          Icons.sticky_note_2_outlined,
                          size: 12,
                          color: Colors.white,
                        ),
                      ),
                    ),
                  ),
                ),
              ),

            // chat icons: open the comments for that passage
            for (final pin in pins.chats)
              Positioned(
                right: 0,
                top: pin.y - 8,
                child: GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onTap: () => widget.onTapThread(pin.t),
                  // big invisible tap area, much larger than the icon
                  child: SizedBox(
                    width: 36,
                    height: 40,
                    child: Align(
                      alignment: Alignment.centerRight,
                      child: Container(
                        width: 18,
                        height: 18,
                        decoration: BoxDecoration(
                          color: widget.palette.accent(context),
                          shape: BoxShape.circle,
                        ),
                        child: Center(
                          child: pin.t.count > 1
                              ? Text(
                                  pin.t.count > 9 ? '9+' : '${pin.t.count}',
                                  style: const TextStyle(
                                    color: Colors.white,
                                    fontSize: 10,
                                    fontWeight: FontWeight.w700,
                                    height: 1,
                                  ),
                                )
                              : const Icon(
                                  Icons.chat_bubble,
                                  size: 10,
                                  color: Colors.white,
                                ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),

            // chat icons: open the comments for that passage
            // for (final pin in pins.chats)
            //   Positioned(
            //     right: 0,
            //     top: pin.y,
            //     child: GestureDetector(
            //       behavior: HitTestBehavior.opaque,
            //       onTap: () => widget.onTapThread(pin.t),
            //       child: SizedBox(
            //         width: ReaderConfig.noteGutter,
            //         height: 24,
            //         child: Center(
            //           child: Container(
            //             width: 16,
            //             height: 16,
            //             decoration: const BoxDecoration(
            //               color: ReaderConfig.accent,
            //               shape: BoxShape.circle,
            //             ),
            //             child: Center(
            //               child: pin.t.count > 1
            //                   ? Text(
            //                       pin.t.count > 9 ? '9+' : '${pin.t.count}',
            //                       style: const TextStyle(
            //                         color: Colors.white,
            //                         fontSize: 9,
            //                         fontWeight: FontWeight.w700,
            //                         height: 1,
            //                       ),
            //                     )
            //                   : const Icon(
            //                       Icons.chat_bubble,
            //                       size: 9,
            //                       color: Colors.white,
            //                     ),
            //             ),
            //           ),
            //         ),
            //       ),
            //     ),
            //   ),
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

    void comment() {
      final r = _selectedRange(state);
      if (r == null) return;
      state.hideToolbar();
      widget.onComment?.call(
        widget.startChar + r.a,
        widget.startChar + r.b,
        widget.text.substring(r.a, r.b),
      );
    }

    Widget action(IconData icon, VoidCallback onTap) => IconButton(
          icon: Icon(icon, color: p.text, size: 20),
          onPressed: onTap,
          padding: EdgeInsets.zero,
          constraints: const BoxConstraints(minWidth: 40, minHeight: 40),
        );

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
          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 4),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              HighlightColorRow(onPick: pick, size: 24),
              const SizedBox(width: 2),
              Container(width: 1, height: 24, color: p.track),
              action(Icons.note_add_outlined, addNote),
              if (widget.onComment != null)
                action(Icons.chat_bubble_outline, comment),
              action(Icons.copy_rounded, () {
                state.copySelection(SelectionChangedCause.toolbar);
                state.hideToolbar();
              }),
            ],
          ),
        ),
      ),
    );
  }
}