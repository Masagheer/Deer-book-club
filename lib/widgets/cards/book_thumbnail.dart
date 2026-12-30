import 'dart:io';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:google_fonts/google_fonts.dart';

import 'package:deer_bookclub_app/controllers/library_edit_controller.dart';
import 'package:deer_bookclub_app/services/image_cache.dart';
import 'package:deer_bookclub_app/widgets/theme/app_colors.dart';

class BookThumbnail extends StatefulWidget {
  final String bookPath; // identity used for selection/drag — book.path
  final String bookTitle;
  final String bookAuthor;
  final String? bookCoverURL;
  final String? bookSize;
  final double? progress;
  final String? starRating;
  final VoidCallback onClick;

  /// Called when the user taps the edit pencil in edit mode.
  final void Function(String bookPath)? onEditCover;

  /// Forwards the drag's global pointer position up to whoever owns the
  /// bin's position, so proximity/glow can be computed there.
  final void Function(Offset globalPosition)? onDragUpdateGlobal;

  /// Staggers the idle "wiggle" animation so a whole row doesn't jiggle
  /// in perfect unison.
  final int index;

  const BookThumbnail({
    super.key,
    required this.bookPath,
    required this.bookTitle,
    required this.bookAuthor,
    required this.bookCoverURL,
    required this.onClick,
    this.bookSize,
    this.progress,
    this.starRating,
    this.onEditCover,
    this.onDragUpdateGlobal,
    this.index = 0,
  });

  @override
  State<BookThumbnail> createState() => _BookThumbnailState();
}

class _BookThumbnailState extends State<BookThumbnail>
    with SingleTickerProviderStateMixin {
  late final AnimationController _wiggleController;
  LibraryEditController? _controller;

  static const List<Map<String, double>> _bookSizes = [
    {"width": 98, "height": 152}, // small
    {"width": 132, "height": 205}, // normal
    {"width": 149, "height": 232}, // large
    {"width": 214, "height": 333}, // x-large
  ];

  @override
  void initState() {
    super.initState();
    // Slightly different period per item (even/odd) so the row feels
    // organic instead of robotically synchronized.
    _wiggleController = AnimationController(
      vsync: this,
      duration: Duration(milliseconds: widget.index.isEven ? 260 : 300),
    )..repeat(reverse: true);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final controller = LibraryEditScope.of(context);
    if (_controller != controller) {
      _controller?.removeListener(_onControllerChanged);
      _controller = controller;
      _controller!.addListener(_onControllerChanged);
    }
  }

  void _onControllerChanged() {
    // Rebuild whenever anything relevant changes: edit mode toggling,
    // this item's selected state, or (most importantly) whether *this*
    // book is the one currently being dragged, which drives the gap
    // placeholder's collapse/reopen animation live.
    if (mounted) setState(() {});
  }

  @override
  void dispose() {
    _controller?.removeListener(_onControllerChanged);
    _wiggleController.dispose();
    super.dispose();
  }

  double get _width {
    switch (widget.bookSize) {
      case "small":
        return _bookSizes[0]["width"]!;
      case "large":
        return _bookSizes[2]["width"]!;
      case "x-large":
        return _bookSizes[3]["width"]!;
      default:
        return _bookSizes[1]["width"]!;
    }
  }

  double get _height {
    switch (widget.bookSize) {
      case "small":
        return _bookSizes[0]["height"]!;
      case "large":
        return _bookSizes[2]["height"]!;
      case "x-large":
        return _bookSizes[3]["height"]!;
      default:
        return _bookSizes[1]["height"]!;
    }
  }

  Widget _cover({bool dimmed = false}) {
    return Container(
      width: _width,
      height: _height,
      clipBehavior: Clip.hardEdge,
      decoration: BoxDecoration(borderRadius: BorderRadius.circular(12)),
      child: Opacity(
        opacity: dimmed ? 0.25 : 1.0,
        child: _buildCoverImage(),
      ),
    );
  }
  

  /// Supports both a saved epub cover (file path) and the static demo
  /// bookclub covers (bundled asset path like 'assets/bookcover.png').
  Widget _buildCoverImage() {
    final url = widget.bookCoverURL;

    if (url == null || url.isEmpty) {
      return Image.asset(
        'assets/bookplaceholder.png',
        fit: BoxFit.cover,
      );
    }

    // Supabase / any web image
    if (url.startsWith('http://') || url.startsWith('https://')) {
      return Image(
        image: netImage(url),
        fit: BoxFit.cover,
        errorBuilder: (context, error, stackTrace) {
          return Image.asset(
            'assets/bookplaceholder.png',
            fit: BoxFit.cover,
          );
        },
      );
    }

    // Flutter bundled asset
    if (url.startsWith('assets/')) {
      return Image.asset(
        url,
        fit: BoxFit.cover,
      );
    }

    // Local EPUB cover saved on the device
    return Image.file(
      File(url),
      fit: BoxFit.cover,
    );
  }
  // Widget _buildCoverImage() {
  //   final url = widget.bookCoverURL;
  //   if (url == null) {
  //     return Image.asset('assets/bookplaceholder.png', fit: BoxFit.cover);
  //   }
  //   if (url.startsWith('assets/')) {
  //     return Image.asset(url, fit: BoxFit.cover);
  //   }
  //   return Image.file(File(url), fit: BoxFit.cover);
  // }

  /// Shown in the row in place of the book while it's being dragged.
  /// Collapses to zero width immediately on pickup — so the neighboring
  /// books slide together to fill the gap while the drag is happening,
  /// not just after the drop — and reopens if the drag is released
  /// without landing on the bin.
  Widget _buildGapPlaceholder(LibraryEditController controller) {
    final isThisOne = controller.draggingPath == widget.bookPath;
    return ClipRect(
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 260),
        curve: Curves.easeOut,
        width: isThisOne ? 0 : _width,
        child: OverflowBox(
          maxWidth: _width,
          alignment: Alignment.centerLeft,
          child: SizedBox(width: _width, height: _height + 40),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final controller = _controller!;
    final isEditMode = controller.isEditMode;
    final isSelected = controller.isSelected(widget.bookPath);

    return LongPressDraggable<String>(
      data: widget.bookPath,
      delay: const Duration(milliseconds: 320),
      feedback: Material(
        color: Colors.transparent,
        // Listens to the controller directly so it can react live as the
        // pointer moves — shrinking, wobbling, and glowing more the
        // closer it gets to the bin, like it's being pulled in.
        child: AnimatedBuilder(
          animation: controller,
          builder: (context, _) {
            final isThisOne = controller.draggingPath == widget.bookPath;
            final proximity = isThisOne ? controller.dragProximity : 0.0;
            final scale = 1.08 - proximity * 0.35;
            final wobble =
                math.sin(proximity * math.pi * 6) * proximity * 0.12;

            return Transform.scale(
              scale: scale,
              child: Transform.rotate(
                angle: -0.05 + wobble,
                child: Container(
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(12),
                    boxShadow: [
                      BoxShadow(
                        color: const Color(0xFFD11A2E)
                            .withOpacity(proximity * 0.55),
                        blurRadius: 18 + proximity * 24,
                        spreadRadius: proximity * 5,
                      ),
                    ],
                  ),
                  child: _cover(),
                ),
              ),
            );
          },
        ),
      ),
      childWhenDragging: _buildGapPlaceholder(controller),
      onDragStarted: () => controller.beginHoldAndDrag(widget.bookPath),
      onDragUpdate: (details) =>
          widget.onDragUpdateGlobal?.call(details.globalPosition),
      onDragEnd: (_) => controller.endDrag(),
      onDraggableCanceled: (_, __) => controller.endDrag(),
      child: GestureDetector(
        onTap: () {
          if (isEditMode) {
            controller.toggleSelected(widget.bookPath);
          } else {
            widget.onClick();
          }
        },
        child: AnimatedBuilder(
          animation: _wiggleController,
          builder: (context, child) {
            final wiggle = isEditMode
                ? (math.sin(_wiggleController.value * math.pi * 2) * 0.02)
                : 0.0;
            return Transform.rotate(angle: wiggle, child: child);
          },
          child: SizedBox(
            width: _width,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Stack(
                  children: [
                    _cover(),

                    // PROGRESS BAR
                    if (widget.progress != null)
                      Positioned(
                        left: 12,
                        right: 12,
                        bottom: 12,
                        child: Stack(
                          children: [
                            Container(
                              height: 5,
                              decoration: BoxDecoration(
                                color: Colors.white.withOpacity(0.35),
                                borderRadius: BorderRadius.circular(20),
                              ),
                            ),
                            FractionallySizedBox(
                              widthFactor: widget.progress!,
                              child: Container(
                                height: 5,
                                decoration: BoxDecoration(
                                  color: Colors.white,
                                  borderRadius: BorderRadius.circular(20),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),

                    // STAR RATING (only when not in edit mode, to keep
                    // the top-right corner free for the edit button)
                    if (widget.starRating != null && !isEditMode)
                      Positioned(
                        top: 5,
                        right: 5,
                        child: Row(
                          children: [
                            SvgPicture.asset('assets/svgs/star.svg',
                                width: 10, height: 10),
                            const SizedBox(width: 5),
                            Text(
                              widget.starRating!,
                              style: GoogleFonts.breeSerif(
                                  fontSize: 13, color: Colors.white),
                            ),
                          ],
                        ),
                      ),

                    // CHECKBOX — top-left, fades/scales in with edit mode
                    Positioned(
                      top: 8,
                      left: 8,
                      child: AnimatedScale(
                        scale: isEditMode ? 1.0 : 0.4,
                        duration: const Duration(milliseconds: 220),
                        curve: Curves.easeOutBack,
                        child: AnimatedOpacity(
                          opacity: isEditMode ? 1.0 : 0.0,
                          duration: const Duration(milliseconds: 180),
                          child: GestureDetector(
                            onTap: () =>
                                controller.toggleSelected(widget.bookPath),
                            child: Container(
                              width: 24,
                              height: 24,
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                color: isSelected
                                    ? const Color(0xFFE94F73)
                                    : Colors.white,
                                border: Border.all(
                                  color: context.colors.accent,
                                  width: 1.5,
                                ),
                                boxShadow: const [
                                  BoxShadow(
                                    color: Colors.black26,
                                    blurRadius: 4,
                                  ),
                                ],
                              ),
                              child: isSelected
                                  ? const Icon(Icons.check,
                                      size: 15, color: Colors.white)
                                  : null,
                            ),
                          ),
                        ),
                      ),
                    ),

                    // EDIT BUTTON — top-right, "edit the cover, don't
                    // delete me" affordance
                    Positioned(
                      top: 5,
                      right: 5,
                      child: AnimatedScale(
                        scale: isEditMode ? 1.0 : 0.4,
                        duration: const Duration(milliseconds: 220),
                        curve: Curves.easeOutBack,
                        child: AnimatedOpacity(
                          opacity: isEditMode ? 1.0 : 0.0,
                          duration: const Duration(milliseconds: 180),
                          child: GestureDetector(
                            onTap: () =>
                                // edit button has been
                                widget.onEditCover?.call(widget.bookPath),
                            child: Container(
                              width: 28,
                              height: 28,
                              decoration: const BoxDecoration(
                                color: Colors.white,
                                shape: BoxShape.circle,
                              ),
                              child: const Center(
                                child: Icon(Icons.edit,
                                    size: 14, color: Color(0xFF444444)),
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                SizedBox(
                  width: _width,
                  child: Column(
                    children: [
                      Text(
                        widget.bookTitle,
                        maxLines: 1,
                        softWrap: false,
                        overflow: TextOverflow.ellipsis,
                        textAlign: TextAlign.center,
                        style: GoogleFonts.breeSerif(
                            fontSize: 13, color: context.colors.text),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        widget.bookAuthor,
                        maxLines: 1,
                        softWrap: false,
                        overflow: TextOverflow.ellipsis,
                        textAlign: TextAlign.center,
                        style: GoogleFonts.figtree(
                          fontSize: 11,
                          color: context.colors.textFaint,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}