import 'package:deer_bookclub_app/widgets/theme/app_colors.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:deer_bookclub_app/controllers/library_edit_controller.dart';

/// The pink "+" that morphs into a red trash bin once edit mode kicks in.
///
/// - Acts as a [DragTarget] so books can be dropped directly on it.
/// - Reacts to [LibraryEditController.dragProximity] even before a book is
///   directly over it, for a "magnetic pull" glow as it gets close.
/// - Tapping it while books are selected (and nothing is being dragged)
///   deletes the selection immediately — the "hit the button" shortcut.
class LibraryActionButton extends StatefulWidget {
  final LibraryEditController controller;
  final VoidCallback onUploadBook;

  const LibraryActionButton({
    super.key,
    required this.controller,
    required this.onUploadBook,
  });

  @override
  State<LibraryActionButton> createState() => _LibraryActionButtonState();
}

class _LibraryActionButtonState extends State<LibraryActionButton>
    with SingleTickerProviderStateMixin {
  late final AnimationController _morph;
  bool _lastEditMode = false;

  @override
  void initState() {
    super.initState();
    _morph = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 320),
    );
    widget.controller.addListener(_syncMorph);
  }

  void _syncMorph() {
    if (widget.controller.isEditMode != _lastEditMode) {
      _lastEditMode = widget.controller.isEditMode;
      if (_lastEditMode) {
        // Entering delete/edit mode: a clear "something changed" cue —
        // a solid buzz plus an audible click.
        HapticFeedback.heavyImpact();
        SystemSound.play(SystemSoundType.click);
        _morph.forward();
      } else {
        HapticFeedback.selectionClick();
        _morph.reverse();
      }
    }
  }

  @override
  void dispose() {
    widget.controller.removeListener(_syncMorph);
    _morph.dispose();
    super.dispose();
  }

  void _handleTap() {
    final controller = widget.controller;
    if (controller.isEditMode) {
      if (controller.selectionCount > 0) {
        HapticFeedback.mediumImpact();
        controller.requestDelete(controller.selectedPaths);
        controller.exitEditMode();
      } else {
        controller.exitEditMode();
      }
    } else {
      widget.onUploadBook();
    }
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: Listenable.merge([_morph, widget.controller]),
      builder: (context, _) {
        final t = _morph.value; // 0 = plus, 1 = bin
        final proximity = widget.controller.dragProximity;

        return DragTarget<String>(
          onWillAcceptWithDetails: (_) => true,
          onAcceptWithDetails: (details) {
            HapticFeedback.heavyImpact();
            widget.controller.requestDelete(widget.controller.selectedPaths);
            widget.controller.exitEditMode();
          },
          builder: (context, candidateData, rejectedData) {
            final isHovering = candidateData.isNotEmpty;
            final glow = t * (0.35 + proximity * 0.65);
            final scale = 1.0 +
                (isHovering ? 0.2 : 0.0) +
                proximity * 0.12; // grows as a book approaches
            final rotation =
                isHovering ? (proximity * 0.15) : 0.0; // slight tilt on hover

            // How far open the lid should swing. Reacts to proximity even
            // before the book is directly over the bin, and swings fully
            // open once a book is actually hovering above it.
            final lidOpen =
                (proximity * 0.7 + (isHovering ? 0.5 : 0.0)).clamp(0.0, 1.0);

            return GestureDetector(
              onTap: _handleTap,
              child: AnimatedScale(
                scale: scale,
                duration: const Duration(milliseconds: 160),
                curve: Curves.easeOutBack,
                child: AnimatedRotation(
                  turns: rotation / (2 * 3.14159),
                  duration: const Duration(milliseconds: 160),
                  child: Container(
                    width: 60,
                    height: 60,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: Color.lerp(
                        context.colors.brand,
                        const Color(0xFFD11A2E),
                        t,
                      ),
                      boxShadow: [
                        BoxShadow(
                          color: const Color(0xFFD11A2E)
                              .withOpacity(0.22 + glow * 0.38),
                          blurRadius: 14 + glow * 26,
                          spreadRadius: glow * 6,
                        ),
                      ],
                    ),
                    child: Center(
                      child: Stack(
                        alignment: Alignment.center,
                        clipBehavior: Clip.none,
                        children: [
                          Opacity(
                            opacity: (1 - t * 2).clamp(0.0, 1.0),
                            child: Transform.rotate(
                              angle: t * 3.14159,
                              child: const Icon(Icons.add,
                                  color: Colors.white, size: 28),
                            ),
                          ),
                          Opacity(
                            opacity: ((t - 0.5) * 2).clamp(0.0, 1.0),
                            child: Transform.rotate(
                              angle: (t - 1) * 3.14159,
                              child: const Icon(Icons.delete_outline,
                                  color: Colors.white, size: 26),
                            ),
                          ),
                          // The lid: a separate little bar riding on top
                          // of the bin glyph, hinged at its left edge, so
                          // it visibly flips open as a book gets close.
                          if (t > 0.4)
                            Positioned(
                              top: 9,
                              child: Opacity(
                                opacity: ((t - 0.4) / 0.6).clamp(0.0, 1.0),
                                child: Transform.rotate(
                                  angle: -lidOpen * 0.9,
                                  alignment: Alignment.bottomLeft,
                                  child: Container(
                                    width: 15,
                                    height: 2.6,
                                    decoration: BoxDecoration(
                                      color: Colors.white,
                                      borderRadius: BorderRadius.circular(2),
                                    ),
                                  ),
                                ),
                              ),
                            ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            );
          },
        );
      },
    );
  }
}