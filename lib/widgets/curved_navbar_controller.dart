import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:deer_bookclub_app/screens/homepage.dart';
import 'package:deer_bookclub_app/screens/bookclub/bookclubs_page.dart';
import 'package:deer_bookclub_app/screens/bookclub/create_new_bookclub.dart';
import 'package:deer_bookclub_app/controllers/library_edit_controller.dart';
import 'package:deer_bookclub_app/widgets/theme/app_colors.dart';

class CurvedNavbar extends StatefulWidget {
  final int selectedIndex;
  final Function(int) onChanged;
  final VoidCallback onUploadBook;
  final LibraryEditController controller;
  final VoidCallback? onBookclubCreated;

  /// Lets the parent measure this button's on-screen position so it can
  /// compute drag proximity while a book is being dragged toward it.
  final GlobalKey? binKey;

  const CurvedNavbar({
    super.key,
    required this.selectedIndex,
    required this.onChanged,
    required this.onUploadBook,
    required this.controller,
    this.onBookclubCreated,
    this.binKey,
  });

  @override
  State<CurvedNavbar> createState() => _CustomNavbarState();
}

class _CustomNavbarState extends State<CurvedNavbar>
    with SingleTickerProviderStateMixin {
  bool isMenuOpen = false;

  // Drives the plus -> trash bin morph. 0 = plus, 1 = bin.
  late final AnimationController _morph;
  bool _lastEditMode = false;

  @override
  void initState() {
    super.initState();
    _morph = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 320),
    );
    widget.controller.addListener(_syncEditMode);
  }

  void _syncEditMode() {
    final isEdit = widget.controller.isEditMode;
    if (isEdit == _lastEditMode) return;
    _lastEditMode = isEdit;

    if (isEdit) {
      HapticFeedback.heavyImpact();
      SystemSound.play(SystemSoundType.click);
      if (isMenuOpen) {
        // The upload/create-bookclub speed dial doesn't make sense to
        // show while the trash bin is active — close it.
        setState(() => isMenuOpen = false);
      }
      _morph.forward();
    } else {
      HapticFeedback.selectionClick();
      _morph.reverse();
    }
  }

  void _handleActionTap() {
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
      setState(() {
        isMenuOpen = !isMenuOpen;
      });
    }
  }

  @override
  void dispose() {
    widget.controller.removeListener(_syncEditMode);
    _morph.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Stack(
      children: [
        // Navbar SVG
        Positioned(
          bottom: -1, //negative number pushes it down more
          left: 0,
          right: 0,
          child: MediaQuery(
            data: MediaQuery.of(context).copyWith(textScaleFactor: 1.0),
            child: SizedBox(
              width: double.infinity,
              child: SvgPicture.asset(
                'assets/svgs/Curved-Navbar.svg',
                width: MediaQuery.of(context).size.width,
                fit: BoxFit.fill,
                alignment: Alignment.center,
              ),
            ),
          ),
        ),

        // FAB Menu Speed Dial (upload ebook / create bookclub)
        Positioned(
          bottom: 145,
          left: 0,
          right: 0,
          child: IgnorePointer(
            ignoring: !isMenuOpen,
            child: Center(
              child: AnimatedOpacity(
                opacity: isMenuOpen ? 1 : 0,
                duration: const Duration(milliseconds: 220),
                child: AnimatedScale(
                  scale: isMenuOpen ? 1 : 0.7,
                  duration: const Duration(milliseconds: 250),
                  curve: Curves.easeOutBack,
                  child: AnimatedSlide(
                    offset: isMenuOpen ? Offset.zero : const Offset(0, 0.1),
                    duration: const Duration(milliseconds: 250),
                    curve: Curves.easeOut,
                    child: Column(
                      children: [
                        Container(
                          width: 220,
                          decoration: BoxDecoration(
                            color: context.colors.card,
                            borderRadius: BorderRadius.circular(12),
                            boxShadow: const [
                              BoxShadow(
                                color: Colors.black12,
                                blurRadius: 20,
                                offset: Offset(0, 8),
                              )
                            ],
                          ),
                          child: Column(
                            children: [
                              _menuButton(
                                title: "Upload Ebook",
                                onTap: widget.onUploadBook,
                              ),
                              Divider(
                                  height: 1, color: context.colors.divider),
                              _menuButton(
                                title: "Create Booclub",
                                onTap: () async {
                                  final created = await Navigator.push<bool>(
                                    context,
                                    MaterialPageRoute(
                                      builder: (context) =>
                                          const CreateNewBookclubPage(),
                                    ),
                                  );

                                  if (created == true) {
                                    widget.onBookclubCreated?.call();
                                  }
                                },
                              ),
                            ],
                          ),
                        ),
                        Center(
                          child: Transform.translate(
                            offset: const Offset(0, -13),
                            child: Transform.rotate(
                              angle: 0.785398,
                              child: Container(
                                width: 18,
                                height: 18,
                                decoration:
                                    BoxDecoration(color: context.colors.card),
                              ),
                            ),
                          ),
                        )
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),

        // Plus / Trash bin button — a single button that morphs based on
        // whether the library is in edit/delete mode. Acts as a DragTarget
        // so books can be dropped straight onto it.
        Positioned(
          bottom: 84,
          left: 0,
          right: 0,
          child: Center(
            child: Container(
              key: widget.binKey,
              child: AnimatedBuilder(
                animation: Listenable.merge([_morph, widget.controller]),
                builder: (context, _) {
                  final t = _morph.value; // 0 = plus, 1 = bin
                  final proximity = widget.controller.dragProximity;

                  return DragTarget<String>(
                    onWillAcceptWithDetails: (_) => true,
                    onAcceptWithDetails: (details) {
                      HapticFeedback.heavyImpact();
                      widget.controller
                          .requestDelete(widget.controller.selectedPaths);
                      widget.controller.exitEditMode();
                    },
                    builder: (context, candidateData, rejectedData) {
                      final isHovering = candidateData.isNotEmpty;
                      final glow = t * (0.35 + proximity * 0.65);
                      final scale = 1.0 +
                          (isHovering ? 0.2 : 0.0) +
                          proximity * 0.12;
                      final menuRotationTurns = isMenuOpen ? 0.125 : 0.0;
                      final hoverTiltTurns =
                          isHovering ? (proximity * 0.15) / (2 * 3.14159) : 0.0;
                      final lidOpen =
                          (proximity * 0.7 + (isHovering ? 0.5 : 0.0))
                              .clamp(0.0, 1.0);

                      return GestureDetector(
                        onTap: _handleActionTap,
                        child: AnimatedScale(
                          scale: scale,
                          duration: const Duration(milliseconds: 160),
                          curve: Curves.easeOutBack,
                          child: AnimatedRotation(
                            turns: menuRotationTurns + hoverTiltTurns,
                            duration: const Duration(milliseconds: 250),
                            child: Container(
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                boxShadow: [
                                  BoxShadow(
                                    color: Color.lerp(
                                      const Color(0x40E54368),
                                      const Color(0xFFD11A2E)
                                          .withOpacity(0.22 + glow * 0.4),
                                      t,
                                    )!,
                                    offset: const Offset(0, 4),
                                    blurRadius: 4 + glow * 26,
                                    spreadRadius: glow * 6,
                                  ),
                                ],
                              ),
                              child: CircleAvatar(
                                radius: 30,
                                backgroundColor: Color.lerp(
                                  const Color(0xFFE74265),
                                  const Color(0xFFD11A2E),
                                  t,
                                ),
                                child: Center(
                                  child: Stack(
                                    alignment: Alignment.center,
                                    clipBehavior: Clip.none,
                                    children: [
                                      // Plus (fades out as t rises)
                                      Opacity(
                                        opacity: (1 - t * 2).clamp(0.0, 1.0),
                                        child: SvgPicture.asset(
                                          'assets/svgs/Cross.svg',
                                          width: 20,
                                        ),
                                      ),
                                      
                                      // Trash bin (fades in as t rises)
                                      Opacity(
                                        opacity: ((t - 0.5) * 2).clamp(0.0, 1.0),
                                        child: TweenAnimationBuilder<double>(
                                          tween: Tween<double>(end: lidOpen),
                                          duration: const Duration(milliseconds: 160),
                                          curve: Curves.easeOut,
                                          builder: (_, open, __) => CustomPaint(
                                            size: const Size(26, 26),
                                            painter: _BinPainter(open),
                                          ),
                                        ),
                                      ),
                                      // Opacity(
                                      //   opacity:
                                      //       ((t - 0.5) * 2).clamp(0.0, 1.0),
                                      //   child: const Icon(
                                      //     Icons.delete_outline,
                                      //     color: Colors.white,
                                      //     size: 26,
                                      //   ),
                                      // ),
                                      // Lid — hinged bar that swings open
                                      // as a book gets closer.
                                      // if (t > 0.4)
                                      //   Positioned(
                                      //     top: 9,
                                      //     child: Opacity(
                                      //       opacity: ((t - 0.4) / 0.6)
                                      //           .clamp(0.0, 1.0),
                                      //       child: Transform.rotate(
                                      //         angle: -lidOpen * 0.9,
                                      //         alignment: Alignment.bottomLeft,
                                      //         child: Container(
                                      //           width: 15,
                                      //           height: 2.6,
                                      //           decoration: BoxDecoration(
                                      //             color: Colors.white,
                                      //             borderRadius:
                                      //                 BorderRadius.circular(2),
                                      //           ),
                                      //         ),
                                      //       ),
                                      //     ),
                                      //   ),
                                    ],
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ),
                      );
                    },
                  );
                },
              ),
            ),
          ),
        ),

        // Home Icon
        Positioned(
          bottom: 25,
          left: 40,
          child: GestureDetector(
            onTap: () {
              if (widget.controller.isEditMode) return; // don't navigate away mid-edit
              if (widget.selectedIndex != 0) {
                Navigator.pushReplacement(
                  context,
                  PageRouteBuilder(
                    pageBuilder: (context, animation, secondaryAnimation) =>
                        HomePage(),
                    transitionDuration: Duration.zero,
                    reverseTransitionDuration: Duration.zero,
                  ),
                );
              }
              widget.onChanged(0);
            },
            child: Container(
              width: 60,
              height: 60,
              color: Colors.transparent,
              alignment: Alignment.center,
              child: Column(
                children: [
                  SvgPicture.asset(
                    widget.selectedIndex == 0
                        ? 'assets/svgs/Home-filled.svg'
                        : 'assets/svgs/Home.svg',
                    width: 20,
                    height: 20,
                  ),
                  const SizedBox(height: 15),
                  Container(
                    width: 5,
                    height: 5,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: widget.selectedIndex == 0
                          ? const Color.fromARGB(255, 255, 255, 255)
                          : Colors.transparent,
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(
                        color: widget.selectedIndex == 0
                            ? Colors.white.withOpacity(0.4)
                            : Colors.transparent,
                        width: 1.5,
                      ),
                      boxShadow: [
                        BoxShadow(
                          color: widget.selectedIndex == 0
                              ? const Color.fromARGB(255, 255, 255, 255)
                                  .withOpacity(0.5)
                              : Colors.transparent,
                          blurRadius: 10,
                          spreadRadius: 6,
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),

        // Bookclub Icon
        Positioned(
          bottom: 25,
          right: 40,
          child: GestureDetector(
            onTap: () {
              if (widget.controller.isEditMode) return; // don't navigate away mid-edit
              if (widget.selectedIndex != 1) {
                Navigator.pushReplacement(
                  context,
                  PageRouteBuilder(
                    pageBuilder: (context, animation, secondaryAnimation) =>
                        BookclubPage(),
                    transitionDuration: Duration.zero,
                    reverseTransitionDuration: Duration.zero,
                  ),
                );
              }
              widget.onChanged(1);
            },
            child: Container(
              width: 60,
              height: 60,
              color: Colors.transparent,
              alignment: Alignment.center,
              child: Column(
                children: [
                  SvgPicture.asset(
                    widget.selectedIndex == 1
                        ? 'assets/svgs/bookclub-filled.svg'
                        : 'assets/svgs/bookclub.svg',
                    width: 20,
                    height: 20,
                  ),
                  const SizedBox(height: 15),
                  Container(
                    width: 5,
                    height: 5,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: widget.selectedIndex == 1
                          ? const Color.fromARGB(255, 255, 255, 255)
                          : Colors.transparent,
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(
                        color: widget.selectedIndex == 1
                            ? Colors.white.withOpacity(0.4)
                            : Colors.transparent,
                        width: 1.5,
                      ),
                      boxShadow: [
                        BoxShadow(
                          color: widget.selectedIndex == 1
                              ? const Color.fromARGB(255, 255, 255, 255)
                                  .withOpacity(0.5)
                              : Colors.transparent,
                          blurRadius: 10,
                          spreadRadius: 6,
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }
}

// FAB speed dial menu buttons
Widget _menuButton({
  required String title,
  required VoidCallback onTap,
}) {
  return InkWell(
    borderRadius: BorderRadius.circular(20),
    onTap: onTap,
    child: Container(
      height: 42,
      alignment: Alignment.center,
      child: Text(
        title,
        style: GoogleFonts.figtree(fontSize: 14),
      ),
    ),
  );
}

class _BinPainter extends CustomPainter {
  final double open; // 0 = closed, 1 = fully open
  _BinPainter(this.open);

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = Colors.white
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;

    // body: open at the top, so the lid is the only line there
    canvas.drawPath(
      Path()
        ..moveTo(6.5, 10)
        ..lineTo(7.5, 21)
        ..quadraticBezierTo(7.7, 23, 9.5, 23)
        ..lineTo(16.5, 23)
        ..quadraticBezierTo(18.3, 23, 18.5, 21)
        ..lineTo(19.5, 10),
      paint,
    );
    canvas.drawLine(const Offset(11, 12.5), const Offset(11, 19), paint);
    canvas.drawLine(const Offset(15, 12.5), const Offset(15, 19), paint);

    // lid and handle, hinged at the left end
    canvas.save();
    canvas.translate(4.5, 7);
    canvas.rotate(-open * 0.6);
    canvas.drawLine(Offset.zero, const Offset(17, 0), paint);
    canvas.drawPath(
      Path()
        ..moveTo(5.5, 0)
        ..lineTo(5.5, -3)
        ..lineTo(11.5, -3)
        ..lineTo(11.5, 0),
      paint,
    );
    canvas.restore();
  }

  @override
  bool shouldRepaint(_BinPainter old) => old.open != open;
}