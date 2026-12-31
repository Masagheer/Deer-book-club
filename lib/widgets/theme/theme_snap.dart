import 'package:deer_bookclub_app/widgets/theme/app_colors.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_svg/flutter_svg.dart';

/// Sits around the whole app and makes a change between light and dark mode,
/// or to another app colour, land everywhere at once.
///
/// Flutter fades some colours by itself (AnimatedContainer, and plain text).
/// On a page that is covered by another one that fade waits, and would only
/// play when you go back to it: the page would show up in the old colours and
/// then change. So every such fade is finished right after the change.
class ThemeSnap extends StatefulWidget {
  final Widget child;
  const ThemeSnap({super.key, required this.child});

  @override
  State<ThemeSnap> createState() => _ThemeSnapState();
}

class _ThemeSnapState extends State<ThemeSnap> {
  AppColors? _last;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final now = context.colors;
    if (_last != null && _last != now) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) context.visitChildElements(_finish);
      });
    }
    _last = now;
  }

  static void _finish(Element e) {
    if (e is StatefulElement) {
      final state = e.state;
      if (state is ImplicitlyAnimatedWidgetState) {
        // ignore: invalid_use_of_protected_member
        final c = state.controller;
        if (c.isAnimating) c.value = 1;
      }
    }
    e.visitChildren(_finish);
  }

  @override
  Widget build(BuildContext context) => AnnotatedRegion<SystemUiOverlayStyle>(
        // the clock and battery icons, when the phone shows them
        value: (Theme.of(context).brightness == Brightness.dark
                ? SystemUiOverlayStyle.light
                : SystemUiOverlayStyle.dark)
            .copyWith(
          statusBarColor: Colors.transparent,
          systemNavigationBarColor: Colors.transparent,
        ),
        // the icons in assets/svgs are drawn in "currentColor"
        child: DefaultSvgTheme(
          theme: SvgTheme(currentColor: context.colors.brand),
          child: widget.child,
        ),
      );
}
