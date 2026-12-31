import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:deer_bookclub_app/widgets/buttons/slide_button.dart';
import 'package:deer_bookclub_app/widgets/layout/screen_fit.dart';
import 'package:deer_bookclub_app/widgets/onboarding/story_scene.dart';
import 'package:deer_bookclub_app/widgets/theme/app_colors.dart';
import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';
import 'package:google_fonts/google_fonts.dart';

import 'auth_page.dart';

/// The words of one slide. [marked] is the underlined part of the first line.
class _Slide {
  final String before, marked, after, secondLine, subtitle;
  const _Slide(
      this.before, this.marked, this.after, this.secondLine, this.subtitle);
}

const _slides = [
  _Slide('Read ', 'together', ',', 'in real time',
      'See how far your friends are,\nand cheer them on as you go.'),
  _Slide('Drop ', 'comments', '', 'right in the book',
      'Highlight a line and talk about it,\nright where it happened.'),
  _Slide('Your ', 'whole year', '', 'of reading',
      'Keep your streak alive, then look back\nat the year with your club.'),
];

/// What people see when they first open the app: one landscape that goes from
/// morning to night while they slide. StoryPainter draws it.
class OnBoardingPage extends StatefulWidget {
  const OnBoardingPage({super.key});

  @override
  State<OnBoardingPage> createState() => _OnBoardingPageState();
}

class _OnBoardingPageState extends State<OnBoardingPage>
    with SingleTickerProviderStateMixin {
  final _scene = StoryScene();
  late final Ticker _ticker = createTicker(_tick);
  Duration _last = Duration.zero;

  StoryLand? _land;
  ui.Image? _grain;

  int _index = 0; // the slide we are on, or on the way to
  bool _held = false; // a finger is moving the picture
  bool _left = false;

  static const _end = 2.0;

  @override
  void initState() {
    super.initState();
    _ticker.start();
    makeGrain().then((image) {
      if (!mounted) return image.dispose();
      setState(() => _grain = image);
    });
    // names and comments are measured once, so do it with the right font
    GoogleFonts.pendingFonts([
      GoogleFonts.figtree(fontWeight: FontWeight.w600),
      GoogleFonts.figtree(fontWeight: FontWeight.w700),
      GoogleFonts.breeSerif(),
    ]).then((_) {
      if (mounted) setState(() => _land?.fontsLoaded());
    }).catchError((Object _) {});
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _scene.still = MediaQuery.disableAnimationsOf(context);
  }

  @override
  void dispose() {
    _ticker.dispose();
    _scene.dispose();
    _grain?.dispose();
    super.dispose();
  }

  void _tick(Duration now) {
    // after a pause, carry on instead of jumping ahead
    final seconds = math.min(.05, (now - _last).inMicroseconds / 1e6);
    _last = now;
    if (!_held && _scene.page.value != _index) {
      final away = _index - _scene.page.value;
      _scene.page.value = _scene.still || away.abs() < .001
          ? _index.toDouble()
          : _scene.page.value + away * (1 - math.exp(-seconds * 5));
    }
    _scene.tick(seconds);
  }

  void _go(int slide) {
    _held = false;
    setState(() => _index = slide.clamp(0, _slides.length - 1));
  }

  void _next() =>
      _index == _slides.length - 1 ? _finish() : _go(_index + 1);

  void _finish() {
    if (_left) return;
    _left = true;
    Navigator.pushReplacement(
      context,
      MaterialPageRoute(builder: (context) => const AuthPage()),
    );
  }

  void _dragged(DragUpdateDetails d) {
    _held = true;
    final width = context.size?.width ?? 400;
    _scene.page.value =
        (_scene.page.value - d.delta.dx / width).clamp(0.0, _end);
  }

  void _dropped(DragEndDetails d) {
    final speed = d.velocity.pixelsPerSecond.dx;
    final moved = _scene.page.value - _index;
    _go(moved > .15 || speed < -500
        ? _index + 1
        : moved < -.15 || speed > 500
            ? _index - 1
            : _index);
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final padding = MediaQuery.paddingOf(context);
    return Scaffold(
      backgroundColor: StoryColor.ground1.at(0, dark: colors.isDark),
      body: LayoutBuilder(builder: (context, box) {
        final w = box.maxWidth, h = box.maxHeight;
        // The words get their room first, then the picture fills the rest.
        final fit = math.min(w / 402, h / 874).clamp(.8, 1.35);
        final top = headerTop(context) + 8;
        final wordsTop = top + 44 * fit;
        final wordsHeight = 148 * fit;
        final scale =
            math.min(w / 402, (h - wordsTop - wordsHeight - 16) / 580);
        if (_land?.width != w / scale) _land = StoryLand(w / scale);

        // the bar of ground at the bottom is 104 high in the picture
        final bottom = math.max(
            padding.bottom + 4, (104 * scale - SlideButton.height) / 2);

        return Stack(children: [
          Positioned.fill(
            child: GestureDetector(
              behavior: HitTestBehavior.opaque,
              onHorizontalDragUpdate: _dragged,
              onHorizontalDragEnd: _dropped,
              onHorizontalDragCancel: () => _held = false,
              child: RepaintBoundary(
                child: CustomPaint(
                  painter: StoryPainter(
                    scene: _scene,
                    land: _land!,
                    scale: scale,
                    dark: colors.isDark,
                    brand: colors.brand,
                    grain: _grain,
                  ),
                ),
              ),
            ),
          ),
          Positioned(
            top: wordsTop,
            left: 20,
            right: 20,
            height: wordsHeight,
            child: IgnorePointer(
              child: ValueListenableBuilder(
                valueListenable: _scene.page,
                builder: (context, page, _) => Stack(
                  fit: StackFit.expand,
                  children: [
                    for (var i = 0; i < _slides.length; i++)
                      if ((i - page).abs() < .45)
                        Transform.translate(
                          offset: Offset((i - page) * 150, 0),
                          child: Opacity(
                            opacity: 1 - (i - page).abs() / .45,
                            child: FittedBox(
                              fit: BoxFit.scaleDown,
                              alignment: Alignment.topCenter,
                              child: _Words(
                                slide: _slides[i],
                                index: i,
                                scene: _scene,
                                size: fit,
                                dark: colors.isDark,
                                underline: colors.brand,
                              ),
                            ),
                          ),
                        ),
                  ],
                ),
              ),
            ),
          ),
          Positioned(
            top: top,
            left: 24,
            right: 8,
            height: 48,
            child: ValueListenableBuilder(
              valueListenable: _scene.page,
              builder: (context, page, skip) {
                final color = StoryColor.title.at(page, dark: colors.isDark);
                return Row(children: [
                  for (var i = 0; i < _slides.length; i++)
                    Container(
                      width: 34,
                      height: 5,
                      margin: const EdgeInsets.only(right: 8),
                      decoration: BoxDecoration(
                        color: color.withValues(
                            alpha: .25 + .75 * (page - i + 1).clamp(0, 1)),
                        borderRadius: BorderRadius.circular(3),
                      ),
                    ),
                  const Spacer(),
                  TextButton(
                    onPressed: _finish,
                    style: TextButton.styleFrom(
                      foregroundColor: color,
                      minimumSize: const Size(64, 48),
                    ),
                    child: Text(
                      'Skip',
                      style: GoogleFonts.figtree(
                          fontSize: 16, fontWeight: FontWeight.w600),
                    ),
                  ),
                ]);
              },
            ),
          ),
          Positioned(
            left: 24,
            right: 24,
            bottom: bottom,
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 480),
                child: SlideButton(
                  label: _index == _slides.length - 1
                      ? 'Slide to get started'
                      : 'Slide to continue',
                  semanticLabel: _index == _slides.length - 1
                      ? 'Get started'
                      : 'Continue',
                  onDone: _next,
                  // the picture moves along with the button
                  onSlide: (slid) {
                    _held = true;
                    _scene.page.value = math.min(_index + slid, _end);
                  },
                  onCancel: () => _held = false,
                ),
              ),
            ),
          ),
        ]);
      }),
    );
  }
}

/// The two big lines, with one part underlined by hand, and the small ones.
class _Words extends StatelessWidget {
  final _Slide slide;
  final int index;
  final StoryScene scene;
  final double size;
  final bool dark;
  final Color underline;

  const _Words({
    required this.slide,
    required this.index,
    required this.scene,
    required this.size,
    required this.dark,
    required this.underline,
  });

  @override
  Widget build(BuildContext context) {
    // the colours of this slide, also while it moves away
    final at = index.toDouble();
    final title = GoogleFonts.breeSerif(
      fontSize: 34 * size,
      height: 1.18,
      color: StoryColor.title.at(at, dark: dark),
    );
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text.rich(
          textAlign: TextAlign.center,
          textScaler: TextScaler.noScaling,
          TextSpan(style: title, children: [
            TextSpan(text: slide.before),
            WidgetSpan(
              alignment: PlaceholderAlignment.baseline,
              baseline: TextBaseline.alphabetic,
              child: CustomPaint(
                painter: _Underline(
                  scene,
                  index,
                  index == 0
                      ? (dark
                          ? const Color(0xFFA8662A)
                          : const Color(0xFFFFB84D))
                      : underline,
                ),
                child: Text(slide.marked,
                    style: title, textScaler: TextScaler.noScaling),
              ),
            ),
            TextSpan(text: '${slide.after}\n${slide.secondLine}'),
          ]),
        ),
        SizedBox(height: 10 * size),
        Text(
          slide.subtitle,
          textAlign: TextAlign.center,
          style: GoogleFonts.figtree(
            fontSize: 16.5 * size,
            height: 1.38,
            fontWeight: FontWeight.w500,
            color: StoryColor.words.at(at, dark: dark),
          ),
        ),
      ],
    );
  }
}

class _Underline extends CustomPainter {
  final StoryScene scene;
  final int slide;
  final Color color;
  _Underline(this.scene, this.slide, this.color) : super(repaint: scene);

  @override
  void paint(Canvas canvas, Size size) {
    final drawn = scene.underline(slide);
    if (drawn <= 0) return;
    final y = size.height * .86, thick = size.height * .26;
    final line = Path()
      ..moveTo(thick * .35, y)
      ..quadraticBezierTo(size.width / 2, y - thick * .65,
          size.width - thick * .35, y - thick * .1);
    final whole = line.computeMetrics().first;
    canvas.drawPath(
      whole.extractPath(0, whole.length * drawn),
      Paint()
        ..color = color.withValues(alpha: .9)
        ..style = PaintingStyle.stroke
        ..strokeCap = StrokeCap.round
        ..strokeWidth = thick,
    );
  }

  @override
  bool shouldRepaint(_Underline old) =>
      old.slide != slide || old.color != color;
}
