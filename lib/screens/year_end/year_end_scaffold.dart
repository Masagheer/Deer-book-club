import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import 'package:deer_bookclub_app/widgets/headers/go_back_header_tab.dart';
import 'package:deer_bookclub_app/widgets/theme/app_colors.dart';

/// The page every year-end screen sits on: the app's header, content that
/// scrolls when the phone is small, and buttons pinned to the bottom.
class YearEndScaffold extends StatelessWidget {
  final String title;
  final Widget child;
  final List<Widget> bottom;
  final Widget? overlay; // confetti
  final bool scroll;

  const YearEndScaffold({
    super.key,
    this.title = 'Year-end voting',
    required this.child,
    this.bottom = const [],
    this.overlay,
    this.scroll = true,
  });

  @override
  Widget build(BuildContext context) {
    // the header is drawn from the very top, whatever the status bar's height
    final headerRoom = (100 - MediaQuery.paddingOf(context).top).clamp(
      52.0,
      100.0,
    );
    const side = EdgeInsets.symmetric(horizontal: 24);
    return Scaffold(
      backgroundColor: context.colors.page,
      body: Stack(
        children: [
          SafeArea(
            child: Column(
              children: [
                SizedBox(height: headerRoom),
                Expanded(
                  child: scroll
                      ? SingleChildScrollView(
                          padding: side.copyWith(top: 12, bottom: 20),
                          child: child,
                        )
                      : child,
                ),
                if (bottom.isNotEmpty)
                  Padding(
                    padding: side.copyWith(top: 10, bottom: 16),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: bottom,
                    ),
                  ),
              ],
            ),
          ),
          GoBackHeaderTab(
            pageName: title,
            goBackLabel: 'Go Back',
            onPressed: () => Navigator.maybePop(context),
          ),
          if (overlay != null) Positioned.fill(child: overlay!),
        ],
      ),
    );
  }
}

/// Small pink line, big title, grey sentence: centred, as in Figma.
class YearEndHeading extends StatelessWidget {
  final String eyebrow;
  final String title;
  final String? text;
  const YearEndHeading(this.eyebrow, this.title, [this.text])
    : super(key: null);

  @override
  Widget build(BuildContext context) => SizedBox(
    width: double.infinity,
    child: Column(
      children: [
        Text(
          eyebrow.toUpperCase(),
          textAlign: TextAlign.center,
          style: GoogleFonts.figtree(
            fontSize: 13,
            height: 1.4,
            color: context.colors.accentDeep,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          title,
          textAlign: TextAlign.center,
          style: GoogleFonts.breeSerif(fontSize: 28, height: 1.2, color: context.colors.ink),
        ),
        if (text != null) ...[
          const SizedBox(height: 8),
          Text(
            text!,
            textAlign: TextAlign.center,
            style: GoogleFonts.figtree(
              fontSize: 15,
              height: 1.45,
              color: context.colors.inkSoft,
            ),
          ),
        ],
      ],
    ),
  );
}

/// Pink text button.
class YearEndLink extends StatelessWidget {
  final String label;
  final VoidCallback? onTap;
  const YearEndLink(this.label, {super.key, this.onTap});

  @override
  Widget build(BuildContext context) => GestureDetector(
    behavior: HitTestBehavior.opaque,
    onTap: onTap,
    child: ConstrainedBox(
      constraints: const BoxConstraints(minHeight: 48, minWidth: 56),
      child: Center(
        widthFactor: 1,
        heightFactor: 1,
        child: Text(
          label,
          style: GoogleFonts.figtree(
            fontSize: 15,
            fontWeight: FontWeight.w600,
            color: onTap == null ? context.colors.inkLine : context.colors.accentDeep,
          ),
        ),
      ),
    ),
  );
}
