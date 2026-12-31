import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:google_fonts/google_fonts.dart';
import 'login_page.dart';
import 'auth_page.dart';
import 'package:deer_bookclub_app/widgets/backgrounds/cozy_background.dart';
import 'package:deer_bookclub_app/widgets/theme/app_colors.dart';

class _Slide {
  final String title;
  final String subtitle;
  final String image;
  final bool arch;
  final String? wash;

  const _Slide({
    required this.title,
    required this.subtitle,
    required this.image,
    this.arch = false,
    this.wash,
  });
}

const _slides = [
  _Slide(
    title: "Read together,\nin real time",
    subtitle:
        "See your friends' progress, react to highlights and chat inside the book.",
    image: 'assets/onboarding/read_together.webp',
    wash: 'assets/onboarding/waterfall.png',
  ),
  _Slide(
    title: "Curl up with\na good chapter",
    subtitle: "Pick a book, invite your people, and settle in. No rush, no pressure.",
    image: 'assets/onboarding/cat.png',
    arch: true,
  ),
  _Slide(
    title: "Your club,\nyour cozy corner",
    subtitle: "Share favorite lines and talk it over, right where the story happens.",
    image: 'assets/onboarding/waterfall.png',
    arch: true,
  ),
];

class OnBoardingPage extends StatefulWidget {
  const OnBoardingPage({super.key});

  @override
  State<OnBoardingPage> createState() => _OnBoardingPageState();
}

class _OnBoardingPageState extends State<OnBoardingPage> {
  final _controller = PageController();
  int _index = 0;

  bool get _isLast => _index == _slides.length - 1;

  void _finish() {
    Navigator.pushReplacement(
      context,
      MaterialPageRoute(builder: (context) => const AuthPage()),
      // MaterialPageRoute(builder: (context) => const LoginPage()),
    );
  }

  void _next() {
    if (_isLast) {
      _finish();
    } else {
      _controller.nextPage(
        duration: const Duration(milliseconds: 450),
        curve: Curves.easeOutCubic,
      );
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final width = MediaQuery.of(context).size.width;
    // ~95 on your phone; scales with screen width, but never gets silly
    final barH = (width * 0.23).clamp(80.0, 120.0);
    // The curved part of the bar keeps its shape on an iPad; plain black fills
    // the rest.
    final curveW = width < 600 ? width : barH * 402 / 102;
    final sideW = (width - curveW) / 2;

    return Scaffold(
      backgroundColor: context.pick(kCream, AppColors.dark.page),
      body: Stack(
        children: [
          // Slides
          PageView.builder(
            controller: _controller,
            itemCount: _slides.length,
            onPageChanged: (i) => setState(() => _index = i),
            itemBuilder: (context, i) {
              return AnimatedBuilder(
                animation: _controller,
                builder: (context, _) {
                  double page = _index.toDouble();
                  if (_controller.hasClients &&
                      _controller.position.haveDimensions) {
                    page = _controller.page ?? page;
                  }
                  final distance = (page - i).abs().clamp(0.0, 1.0);
                  return _SlideView(
                    slide: _slides[i],
                    scale: 1 - distance * 0.08,
                    opacity: 1 - distance * 0.6,
                    bottomInset: barH + 90,
                  );
                },
              );
            },
          ),

          // Skip
          SafeArea(
            // at the edge of the screen on an iPad too
            left: false,
            right: false,
            child: Align(
              alignment: Alignment.topRight,
              child: AnimatedOpacity(
                duration: const Duration(milliseconds: 250),
                opacity: _isLast ? 0 : 1,
                child: TextButton(
                  onPressed: _isLast ? null : _finish,
                  style: TextButton.styleFrom(
                    minimumSize: const Size(64, 48),
                    padding: const EdgeInsets.symmetric(horizontal: 20),
                  ),
                  child: Text(
                    "Skip",
                    style: GoogleFonts.figtree(
                      fontSize: 15,
                      fontWeight: FontWeight.w600,
                      color: context.colors.textSoft,
                    ),
                  ),
                ),
              ),
            ),
          ),

          // Dots (just above the button)
          Positioned(
            bottom: barH + 44,
            left: 0,
            right: 0,
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: List.generate(_slides.length, (i) {
                final active = i == _index;
                return AnimatedContainer(
                  duration: const Duration(milliseconds: 300),
                  curve: Curves.easeOut,
                  margin: const EdgeInsets.symmetric(horizontal: 4),
                  width: active ? 26 : 8,
                  height: 8,
                  decoration: BoxDecoration(
                    color: active ? context.colors.brand : context.pick(const Color(0xFFE9D9CF), const Color(0xFF5C5250)),
                    borderRadius: BorderRadius.circular(8),
                  ),
                );
              }),
            ),
          ),

          // Black navbar bar (your SVG)
          if (sideW > 0) ...[
            // 1 wider, so no line shows where the parts meet
            Positioned(
              bottom: 0,
              left: 0,
              width: sideW + 1,
              height: barH,
              child: const ColoredBox(color: Colors.black),
            ),
            Positioned(
              bottom: 0,
              right: 0,
              width: sideW + 1,
              height: barH,
              child: const ColoredBox(color: Colors.black),
            ),
          ],
          Positioned(
            bottom: 0,
            left: sideW,
            right: sideW,
            child: SvgPicture.asset(
              'assets/svgs/Navbar-bg.svg',
              width: curveW,
              height: barH,
              fit: BoxFit.fill,
              alignment: Alignment.center,
            ),
          ),

          // Circle button, centered on the bar's top edge (same spot as before)
          Positioned(
            bottom: barH - 30,
            left: 0,
            right: 0,
            child: Center(child: _NextButton(onTap: _next)),
          ),
        ],
      ),
    );
  }
}

class _NextButton extends StatelessWidget {
  final VoidCallback onTap;
  const _NextButton({required this.onTap});

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        boxShadow: [
          BoxShadow(
            color: context.colors.tone(const Color(0x40E54368)), // 25% opacity
            offset: Offset(0, 4),
            blurRadius: 4,
          ),
        ],
      ),
      child: Material(
        color: context.colors.brand,
        shape: const CircleBorder(),
        child: InkWell(
          customBorder: const CircleBorder(),
          onTap: onTap,
          child: const SizedBox(
            width: 60,
            height: 60,
            child: Icon(
              Icons.arrow_forward_ios,
              color: Colors.white,
              size: 20,
            ),
          ),
        ),
      ),
    );
  }
}

class _SlideView extends StatelessWidget {
  final _Slide slide;
  final double scale;
  final double opacity;
  final double bottomInset;

  const _SlideView({
    required this.slide,
    required this.scale,
    required this.opacity,
    required this.bottomInset,
  });

  @override
  Widget build(BuildContext context) {
    final tablet = MediaQuery.sizeOf(context).shortestSide >= 600;
    return Stack(
      children: [
        if (slide.wash != null)
          Positioned.fill(
            child: CozyBackground(
              image: slide.wash,
              washOpacity: 0.35,
              child: const SizedBox.shrink(),
            ),
          ),
        SafeArea(
          bottom: false,
          child: Padding(
            padding: EdgeInsets.fromLTRB(28, 56, 28, bottomInset),
            child: Column(
              children: [
                Expanded(
                  child: Opacity(
                    opacity: opacity,
                    child: Transform.scale(
                      scale: scale,
                      child: Center(child: _Hero(slide: slide)),
                    ),
                  ),
                ),
                SizedBox(height: tablet ? 36 : 24),
                Text(
                  slide.title,
                  textAlign: TextAlign.center,
                  style: GoogleFonts.breeSerif(
                    fontSize: tablet ? 44 : 32,
                    height: 1.15,
                    color: context.colors.text,
                  ),
                ),
                const SizedBox(height: 12),
                ConstrainedBox(
                  // two even lines on an iPad
                  constraints:
                      BoxConstraints(maxWidth: tablet ? 460 : double.infinity),
                  child: Text(
                    slide.subtitle,
                    textAlign: TextAlign.center,
                    style: GoogleFonts.figtree(
                      fontSize: tablet ? 20 : 16,
                      height: 1.4,
                      color: context.colors.textSoft,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

class _Hero extends StatelessWidget {
  final _Slide slide;
  const _Hero({required this.slide});

  @override
  Widget build(BuildContext context) {
    if (!slide.arch) {
      // the drawing is made for a light page, so in dark mode it sits on a card
      return AspectRatio(
        aspectRatio: 1204 / 1236,
        child: DecoratedBox(
          decoration: BoxDecoration(
            color: context.colors.isDark ? Colors.white : null,
            borderRadius: BorderRadius.circular(28),
          ),
          child: Image.asset(slide.image, fit: BoxFit.contain),
        ),
      );
    }

    const radius = BorderRadius.vertical(
      top: Radius.circular(500),
      bottom: Radius.circular(28),
    );

    return AspectRatio(
      aspectRatio: 0.8,
      child: Container(
        decoration: BoxDecoration(
          borderRadius: radius,
          boxShadow: [
            BoxShadow(
              color: context.pick(
                  const Color(0xFFD9A98F), Colors.black).withOpacity(0.35),
              blurRadius: 24,
              offset: const Offset(0, 12),
            ),
          ],
        ),
        child: ClipRRect(
          borderRadius: radius,
          child: SizedBox.expand(
            child: Image.asset(slide.image, fit: BoxFit.cover),
          ),
        ),
      ),
    );
  }
}