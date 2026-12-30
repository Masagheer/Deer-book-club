import 'package:flutter/material.dart';
import 'package:deer_bookclub_app/widgets/theme/app_colors.dart';

const kCream = Color(0xFFFFF8F0);
const kPink = Color(0xFFEC3E60);

/// Solid background with an optional soft watercolor wash fading out from the top.
class CozyBackground extends StatelessWidget {
  final Widget child;
  final String? image;
  final double washOpacity;
  final Color? color; // cream, or the dark page, when null

  const CozyBackground({
    super.key,
    required this.child,
    this.image = 'assets/onboarding/waterfall.png',
    this.washOpacity = 0.28,
    this.color,
  });

  @override
  Widget build(BuildContext context) {
    return ColoredBox(
      color: color ?? context.pick(kCream, AppColors.dark.page),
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
  final Color? backgroundColor; // the page colour when null
  final String? washImage;

  const CozyAuthScaffold({
    super.key,
    required this.children,
    this.mainAxisAlignment = MainAxisAlignment.center,
    this.backgroundColor,
    this.washImage,
  });

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: backgroundColor ?? context.colors.page,
      body: CozyBackground(
        color: backgroundColor ?? context.colors.page,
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