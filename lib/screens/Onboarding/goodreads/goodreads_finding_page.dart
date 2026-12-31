import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:deer_bookclub_app/models/goodreads_book.dart';
import 'package:deer_bookclub_app/services/goodreads/goodreads_import_controller.dart';
import 'package:deer_bookclub_app/widgets/buttons/gradient_button.dart';
import 'package:deer_bookclub_app/widgets/buttons/pressable_text_button.dart';
import 'package:deer_bookclub_app/widgets/goodreads/gr_widgets.dart';
import 'goodreads_flow.dart';
import 'package:deer_bookclub_app/widgets/popups/bottom_sheet_popup.dart';
import 'package:deer_bookclub_app/widgets/transitions/slide_route.dart';
import 'goodreads_shelf_page.dart';
import 'package:deer_bookclub_app/widgets/theme/app_colors.dart';

/// Screen D — "Finding your books". The numbers are REAL:
///  - parsing:  bytes of the file read so far
///  - matching: books whose cover lookup has finished
class GoodreadsFindingPage extends StatefulWidget {
  /// False when opened from account settings or the "books are ready" popup.
  final bool onboarding;

  const GoodreadsFindingPage({super.key, this.onboarding = true});

  @override
  State<GoodreadsFindingPage> createState() => _GoodreadsFindingPageState();
}

class _GoodreadsFindingPageState extends State<GoodreadsFindingPage>
    with SingleTickerProviderStateMixin {
  final _ctrl = GoodreadsImportController.instance;
  bool _popupShown = false;

  late final AnimationController _loop = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 2600),
  )..repeat();

  @override
  void initState() {
    super.initState();
    _ctrl.leaveBackground(); // this screen shows the result itself
    _ctrl.addListener(_onChange);
    WidgetsBinding.instance.addPostFrameCallback((_) => _onChange());
  }

  @override
  void dispose() {
    _ctrl.removeListener(_onChange);
    _loop.dispose();
    super.dispose();
  }

  /// Leaving this screen in any way (button, Skip, back gesture) never stops
  /// the import. From here on the app-wide popup announces the result.
  void _handOver() {
    _popupShown = true;
    _ctrl.removeListener(_onChange);
    _ctrl.moveToBackground();
  }

  void _finishInBackground() {
    if (_popupShown) return;
    final messenger = ScaffoldMessenger.of(context);
    leaveGoodreadsImport(context, onboarding: widget.onboarding);
    messenger
      ..clearSnackBars()
      ..showSnackBar(const SnackBar(
        duration: Duration(seconds: 3),
        content: Text(
            'Still importing. We\'ll let you know when your books are ready.'),
      ));
    _handOver();
  }

  void _onChange() {
    if (!mounted || _popupShown) return;
    if (_ctrl.phase == ImportPhase.ready) {
      _popupShown = true;
      _loop.stop();
      _showResult();
    } else if (_ctrl.phase == ImportPhase.failed && _ctrl.error != null) {
      _popupShown = true;
      _loop.stop();
      _showError();
    }
  }

  // Screen E — success / partial (the same popup used after OTP verification)
  void _showResult() {
    final eligible = _ctrl.eligibleCount;

    SuccessBottomSheetPopup(
      context,
      title: 'Import successful',
      paragraph: '$eligible read books found. Review them before adding them to your library.',
      buttonText: 'Review your books',
      showCloseButton: true,
      dismissOnOutsideTap: true,
      onPressed: () {
        Navigator.pop(context); // the popup
        Navigator.push(
            context,
            SlideRoute(
                page: GoodreadsShelfPage(onboarding: widget.onboarding)));
      },
      secondaryButtonText: 'Continue, review later',
      onSecondaryPressed: () =>
          leaveGoodreadsImport(context, onboarding: widget.onboarding),
    );
  }

  // Screen F — same popup, error icon
  void _showError() {
    final e = _ctrl.error!;
    final noBooks = e.kind == ImportErrorKind.noEligible;
    SuccessBottomSheetPopup(
      context,
      icon: Icons.priority_high_rounded,
      title: noBooks ? 'No books to import' : 'Import stopped',
      paragraph: e.message,
      buttonText: 'Try again',
      showCloseButton: true,
      onPressed: () {
        Navigator.pop(context); // the popup
        Navigator.pop(context); // back to the file screen
      },
      secondaryButtonText: widget.onboarding ? 'Skip for now' : 'Not now',
      onSecondaryPressed: () =>
          leaveGoodreadsImport(context, onboarding: widget.onboarding),
    );
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      onPopInvokedWithResult: (didPop, _) {
        if (didPop && !_popupShown) _handOver();
      },
      child: _page(),
    );
  }

  Widget _page() {
    return Scaffold(
      backgroundColor: context.colors.page,
      body: Stack(
        children: [
          SafeArea(
            child: ListenableBuilder(
              listenable: _ctrl,
              builder: (context, _) {
                final parsing = _ctrl.phase == ImportPhase.parsing ||
                    _ctrl.phase == ImportPhase.fileReady;
                final total = _ctrl.totalToMatch;
                final fraction = parsing
                    ? _ctrl.parseFraction
                    : (total == 0 ? 0.0 : _ctrl.matchedCount / total);
                final done = _ctrl.phase == ImportPhase.ready;

                final status = parsing
                    ? 'Finding your books...'
                    : (done ? 'All matched' : 'Matching covers and details...');
                final detail = parsing
                    ? '${_ctrl.rowsChecked} books checked'
                    : '${_ctrl.matchedCount} of $total books processed';

                return Column(
                  children: [
                    Expanded(
                      child: SingleChildScrollView(
                        physics: const ClampingScrollPhysics(),
                        padding:
                            const EdgeInsets.fromLTRB(22, kHeaderClear + 8, 22, 16),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Eyebrow('Reading history'),
                            const SizedBox(height: 6),
                            const PageTitle('Finding your books...'),
                            const SizedBox(height: 8),
                            const PageSubtitle(
                                'We\'re picking out the books on your Read shelf.'),
                            const SizedBox(height: 22),
                            SizedBox(
                              height: 210,
                              width: double.infinity,
                              child: AnimatedBuilder(
                                animation: _loop,
                                builder: (context, _) => CustomPaint(
                                  painter: _ShelfPainter(
                                    _loop.value,
                                    done,
                                    circle: context.colors.pinkTint,
                                    scan: context.colors.brand, shelf: context.pick(
                                      const Color(0xFFE6D6CB),
                                      const Color(0xFF6B5E55),
                                    ),
                                  ),
                                ),
                              ),
                            ),
                            const SizedBox(height: 18),
                            TintCard(
                              plain: true,
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Row(
                                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                    children: [
                                      Flexible(
                                        child: Text(status,
                                            style: GoogleFonts.breeSerif(fontSize: 16)),
                                      ),
                                      Text('${(fraction * 100).round()}%',
                                          style: GoogleFonts.figtree(
                                              fontSize: 13.5,
                                              fontWeight: FontWeight.w600,
                                              color: context.colors.accent)),
                                    ],
                                  ),
                                  const SizedBox(height: 10),
                                  _Bar(value: fraction),
                                  const SizedBox(height: 8),
                                  Text(detail,
                                      style: GoogleFonts.figtree(
                                          fontSize: 13, color: context.colors.textHint)),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                    Padding(
                      padding: const EdgeInsets.fromLTRB(22, 0, 22, 20),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          GradientButton(
                            label: 'Check import result',
                            enabled: done,
                            onPressed: _showResult,
                          ),
                          PressableTextButton(
                            label: 'Finish in background',
                            onPressed: _finishInBackground,
                          ),
                        ],
                      ),
                    ),
                  ],
                );
              },
            ),
          ),
          goodreadsHeader(
            onboarding: widget.onboarding,
            onBack: () => Navigator.pop(context),
            onSkip: _finishInBackground,
          ),
        ],
      ),
    );
  }
}

class _Bar extends StatelessWidget {
  final double value;
  const _Bar({required this.value});

  @override
  Widget build(BuildContext context) {
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: value.clamp(0.0, 1.0)),
      duration: const Duration(milliseconds: 350),
      curve: Curves.easeOutCubic,
      builder: (context, v, _) => Container(
        height: 8,
        decoration: BoxDecoration(
          color: context.colors.softFill,
          borderRadius: BorderRadius.circular(4),
        ),
        alignment: Alignment.centerLeft,
        child: FractionallySizedBox(
          widthFactor: v,
          child: Container(
            decoration: BoxDecoration(
              color: context.colors.brand,
              borderRadius: BorderRadius.circular(4),
            ),
          ),
        ),
      ),
    );
  }
}

/// A little bookshelf: books gently bob while a scan line sweeps across.
class _ShelfPainter extends CustomPainter {
  final double t;
  final bool done;
  final Color circle;
  final Color shelf;
  final Color scan; // the line that sweeps across
  _ShelfPainter(this.t, this.done, {required this.circle, required this.shelf, required this.scan});

  static const _colors = [
    Color(0xFFDCD0F0),
    Color(0xFFFBE3A2),
    Color(0xFFCADFF2),
    Color(0xFFF7C6CF),
    Color(0xFFD5E8D0),
  ];
  static const _heights = [0.52, 0.62, 0.46, 0.58, 0.5];

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width, h = size.height;
    final pulse = 1 + 0.04 * math.sin(2 * math.pi * t);

    canvas.drawCircle(Offset(w / 2, h * 0.45), h * 0.4 * pulse,
        Paint()..color = circle);

    final shelfY = h * 0.84;
    canvas.drawRRect(
      RRect.fromRectAndRadius(
          Rect.fromLTWH(w * 0.14, shelfY, w * 0.72, 9), const Radius.circular(4)),
      Paint()..color = shelf,
    );

    final bookW = w * 0.11;
    final gap = w * 0.025;
    final totalW = _colors.length * bookW + (_colors.length - 1) * gap;
    var x = (w - totalW) / 2;

    for (var i = 0; i < _colors.length; i++) {
      final bob = done ? 0.0 : math.sin(2 * math.pi * (t + i * 0.18)) * 4;
      final bh = h * _heights[i];
      final rect = Rect.fromLTWH(x, shelfY - bh - bob, bookW, bh);
      canvas.drawRRect(
          RRect.fromRectAndRadius(rect, const Radius.circular(5)),
          Paint()..color = _colors[i]);
      canvas.drawRect(
          Rect.fromLTWH(x + 5, rect.top + bh * 0.2, bookW - 10, 3),
          Paint()..color = Colors.white.withValues(alpha: 0.7));
      x += bookW + gap;
    }

    if (!done) {
      final y = h * 0.18 + (shelfY - h * 0.18) * (0.5 + 0.5 * math.sin(2 * math.pi * t));
      canvas.drawRRect(
        RRect.fromRectAndRadius(
            Rect.fromLTWH(w * 0.12, y, w * 0.76, 3), const Radius.circular(2)),
        Paint()..color = scan.withValues(alpha: 0.55),
      );
    }
  }

  @override
  bool shouldRepaint(_ShelfPainter old) => old.t != t || old.done != done || old.shelf != shelf || old.scan != scan;
}
