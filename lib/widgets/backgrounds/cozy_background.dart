import 'package:flutter/material.dart';

const kCream = Color(0xFFFFF8F0);
const kPink = Color(0xFFEC3E60);

/// Solid background with an optional soft watercolor wash fading out from the top.
class CozyBackground extends StatelessWidget {
  final Widget child;
  final String? image;
  final double washOpacity;
  final Color color;

  const CozyBackground({
    super.key,
    required this.child,
    this.image = 'assets/onboarding/waterfall.png',
    this.washOpacity = 0.28,
    this.color = kCream,
  });

  @override
  Widget build(BuildContext context) {
    return ColoredBox(
      color: color,
      child: Stack(
        children: [
          if (image != null)
            Positioned(
              top: 0,
              left: 0,
              right: 0,
              height: MediaQuery.of(context).size.height * 0.4,
              child: IgnorePointer(
                child: ShaderMask(
                  blendMode: BlendMode.dstIn,
                  shaderCallback: (rect) => const LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [Colors.black, Colors.transparent],
                  ).createShader(rect),
                  child: Opacity(
                    opacity: washOpacity,
                    child: Image.asset(image!, fit: BoxFit.cover),
                  ),
                ),
              ),
            ),
          child,
        ],
      ),
    );
  }
}

/// Shared layout for the auth pages: scrolls only when the keyboard needs
/// the space, so nothing overflows. White and plain by default.
class CozyAuthScaffold extends StatelessWidget {
  final List<Widget> children;
  final MainAxisAlignment mainAxisAlignment;
  final Color backgroundColor;
  final String? washImage;

  const CozyAuthScaffold({
    super.key,
    required this.children,
    this.mainAxisAlignment = MainAxisAlignment.center,
    this.backgroundColor = Colors.white,
    this.washImage,
  });

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: backgroundColor,
      body: CozyBackground(
        color: backgroundColor,
        image: washImage,
        child: SafeArea(
          child: LayoutBuilder(
            builder: (context, constraints) {
              return SingleChildScrollView(
                keyboardDismissBehavior:
                    ScrollViewKeyboardDismissBehavior.onDrag,
                padding: const EdgeInsets.symmetric(horizontal: 20),
                child: ConstrainedBox(
                  constraints:
                      BoxConstraints(minHeight: constraints.maxHeight),
                  child: Column(
                    mainAxisAlignment: mainAxisAlignment,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: children,
                  ),
                ),
              );
            },
          ),
        ),
      ),
    );
  }
}