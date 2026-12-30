import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:deer_bookclub_app/screens/Onboarding/welcome_page.dart';
import 'package:deer_bookclub_app/widgets/common/tap_target.dart';
import 'package:deer_bookclub_app/widgets/headers/go_back_header_tab.dart';
import 'package:deer_bookclub_app/widgets/headers/step_progress_bar.dart';
import 'package:deer_bookclub_app/widgets/theme/app_colors.dart';

/// Name of the Goodreads intro route. The profile-link step keeps the stack
/// down to this page, so "Go Back" from step 4 lands here.
const kGoodreadsIntroRoute = 'goodreads-intro';

/// The ONE shared header for the Goodreads steps (Go Back | progress | Skip).
/// Step 3 = import the library, step 4 = add the profile link.
/// Outside onboarding ([onboarding] = false) it shows a title and no Skip.
GoBackHeaderTab goodreadsHeader({
  required VoidCallback onBack,
  required VoidCallback? onSkip, // null = disabled (e.g. while saving)
  int step = 3,
  bool onboarding = true,
}) {
  if (!onboarding) {
    return GoBackHeaderTab(
      pageName: 'Goodreads Import',
      goBackLabel: 'Go Back',
      onPressed: onBack,
    );
  }
  return GoBackHeaderTab(
    goBackLabel: 'Go Back',
    onPressed: onBack,
    center: StepProgressBar(step: step, total: 4, previousStep: step - 1),
    actionLabel: 'Skip',
    onActionPressed: onSkip,
  );
}

/// The profile is set up: on to "Welcome!" and creating, joining or
/// discovering a bookclub.
void finishOnboarding(BuildContext context) {
  Navigator.pushAndRemoveUntil(
    context,
    MaterialPageRoute(builder: (_) => const WelcomePage()),
    (route) => false,
  );
}

const double kHeaderClear = 52;

class Eyebrow extends StatelessWidget {
  final String text;
  const Eyebrow(this.text, {super.key});

  @override
  Widget build(BuildContext context) => Text(
        text.toUpperCase(),
        style: GoogleFonts.figtree(
          fontSize: 12,
          letterSpacing: 0.8,
          fontWeight: FontWeight.w500,
          color: context.colors.accent,
        ),
      );
}

class PageTitle extends StatelessWidget {
  final String text;
  const PageTitle(this.text, {super.key});

  @override
  Widget build(BuildContext context) => Text(
        text,
        style: GoogleFonts.breeSerif(
            fontSize: 28, height: 1.15, color: context.colors.text),
      );
}

class PageSubtitle extends StatelessWidget {
  final String text;
  const PageSubtitle(this.text, {super.key});

  @override
  Widget build(BuildContext context) => Text(
        text,
        style: GoogleFonts.figtree(
            fontSize: 15, height: 1.35, color: context.colors.textSoft),
      );
}

/// Soft pink card used across the flow.
class TintCard extends StatelessWidget {
  final Widget child;
  final EdgeInsets padding;
  final bool plain; // white card with a grey border
  const TintCard({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(16),
    this.plain = false,
  });

  @override
  Widget build(BuildContext context) => Container(
        width: double.infinity,
        padding: padding,
        decoration: BoxDecoration(
          color: plain ? context.colors.card : context.colors.pinkTint,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: plain ? context.colors.fieldBorder : context.colors.pinkTintBorder),
        ),
        child: child,
      );
}

/// Pink text link with a 44px-high tap area.
class TextLink extends StatelessWidget {
  final String label;
  final VoidCallback? onTap;
  final bool center;
  const TextLink(this.label, {super.key, this.onTap, this.center = true});

  @override
  Widget build(BuildContext context) {
    final link = TapTarget(
      minSize: 44,
      onTap: onTap,
      child: Text(
        label,
        textAlign: TextAlign.center,
        style: GoogleFonts.figtree(
          fontSize: 13.5,
          color: context.colors.accent,
          fontWeight: FontWeight.w500,
        ),
      ),
    );
    return center ? Center(child: link) : link;
  }
}

class StatusPill extends StatelessWidget {
  final String label;
  final Color background;
  final Color foreground;
  const StatusPill({
    super.key,
    required this.label,
    required this.background,
    required this.foreground,
  });

  @override
  Widget build(BuildContext context) => AnimatedContainer(
        duration: const Duration(milliseconds: 220),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
        decoration: BoxDecoration(
          color: background,
          borderRadius: BorderRadius.circular(8),
        ),
        child: Text(
          label,
          style: GoogleFonts.figtree(
            fontSize: 12.5,
            fontWeight: FontWeight.w500,
            color: foreground,
          ),
        ),
      );
}

String formatBytes(int b) {
  if (b < 1024) return '$b B';
  if (b < 1024 * 1024) return '${(b / 1024).toStringAsFixed(0)} KB';
  return '${(b / 1024 / 1024).toStringAsFixed(1)} MB';
}

const _months = [
  'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun',
  'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'
];

/// 'YYYY-MM-DD' -> 'Feb 11, 2021'
String prettyDate(String? iso) {
  if (iso == null) return '';
  final p = iso.split('-');
  if (p.length != 3) return iso;
  final m = int.tryParse(p[1]);
  if (m == null || m < 1 || m > 12) return iso;
  return '${_months[m - 1]} ${int.tryParse(p[2]) ?? p[2]}, ${p[0]}';
}