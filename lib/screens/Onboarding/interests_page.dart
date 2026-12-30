import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'goodreads/goodreads_intro_page.dart';
import 'package:deer_bookclub_app/models/interest_catalog.dart';
import 'package:deer_bookclub_app/services/network_guard.dart';
import 'package:deer_bookclub_app/services/profile_service.dart';
import 'package:deer_bookclub_app/widgets/animations/staggered_entrance.dart';
import 'package:deer_bookclub_app/widgets/buttons/animated_gradient_button.dart';
import 'package:deer_bookclub_app/widgets/buttons/pressable_text_button.dart';
import 'package:deer_bookclub_app/widgets/goodreads/gr_widgets.dart';
import 'package:deer_bookclub_app/widgets/headers/go_back_header_tab.dart';
import 'package:deer_bookclub_app/widgets/headers/step_progress_bar.dart';
import 'package:deer_bookclub_app/widgets/interests/interest_chips.dart';
import 'package:deer_bookclub_app/widgets/transitions/slide_route.dart';
import 'package:deer_bookclub_app/widgets/theme/app_colors.dart';

/// Onboarding — Step 2 of 4: "What do you love to read?"
class InterestsPage extends StatefulWidget {
  const InterestsPage({super.key});

  @override
  State<InterestsPage> createState() => _InterestsPageState();
}

class _InterestsPageState extends State<InterestsPage>
    with SingleTickerProviderStateMixin {
  static const _headerClear = 52.0;

  final InterestSelection _selection = InterestSelection();
  bool _busy = false;

  late final AnimationController _intro = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1100),
  );

  @override
  void initState() {
    super.initState();
    // start after the slide-in transition has mostly finished
    Future.delayed(const Duration(milliseconds: 200), () {
      if (mounted) _intro.forward();
    });
  }

  @override
  void dispose() {
    _intro.dispose();
    _selection.dispose();
    super.dispose();
  }

  void _snack(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context)
      ..clearSnackBars()
      ..showSnackBar(SnackBar(content: Text(message)));
  }

  Future<void> _continue() async {
    if (_busy || !_selection.hasEnough) return;
    setState(() => _busy = true);
    try {
      final online = await NetworkGuard.ensureOnline(
        context,
        message: 'You\'re not connected to the internet.',
      );
      if (!online || !mounted) return;

      await ProfileService.saveInterests(_selection.value.toList());

      if (!mounted) return;
      _goToNextStep();
    } catch (e) {
      debugPrint('INTERESTS SAVE ERROR: $e');
      _snack('Couldn\'t save your picks. Please try again.');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  void _skip() {
    if (_busy) return;
    _goToNextStep();
  }

  /// Next: Goodreads import (shown as 4/4 in the design).
  /// TODO: when a "suggested clubs / people" step exists, push it first.
  void _goToNextStep() {
    Navigator.push(context, SlideRoute(page: const GoodreadsIntroPage(), name: kGoodreadsIntroRoute));
  }

  Widget _enter(double start, double end, Widget child) =>
      StaggeredEntrance(parent: _intro, start: start, end: end, child: child);

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: context.colors.page,
      body: Stack(
        children: [
          SafeArea(
            child: LayoutBuilder(
              builder: (context, c) {
                final h = c.maxHeight;
                final k = (h / 760).clamp(0.72, 1.0).toDouble();
                double g(double v) => v * k;

                final chipH = (44 * k).clamp(38.0, 44.0).toDouble();
                final btnH = (50 * k).clamp(44.0, 50.0).toDouble();
                final bottomPad = (32 * k).clamp(24.0, 32.0).toDouble();

                return Padding(
                  padding: EdgeInsets.fromLTRB(22, 0, 22, bottomPad),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const SizedBox(height: _headerClear),
                      SizedBox(height: g(16)),

                      _enter(
                        0.0,
                        0.4,
                        Text(
                          'What do you love to read?',
                          style: GoogleFonts.breeSerif(
                            fontSize: 26,
                            color: context.colors.text,
                          ),
                        ),
                      ),
                      const SizedBox(height: 8),
                      _enter(
                        0.06,
                        0.46,
                        Text(
                          'Pick at least ${InterestSelection.min}. We\'ll use this to suggest clubs and people to follow.',
                          style: GoogleFonts.figtree(
                            fontSize: 15,
                            color: context.colors.textSoft,
                          ),
                        ),
                      ),
                      SizedBox(height: g(18)),

                      // chips (scrolls only if a LOT of extras get picked)
                      Expanded(
                        child: SingleChildScrollView(
                          physics: const ClampingScrollPhysics(),
                          padding: const EdgeInsets.only(bottom: 8),
                          child: InterestChips(
                            selection: _selection,
                            chipHeight: chipH,
                            runSpacing: g(10),
                            entrance: _intro,
                          ),
                        ),
                      ),

                      // breathing room around "7 picked"
                      SizedBox(height: g(18)),
                      Center(child: InterestCounter(selection: _selection)),
                      SizedBox(height: g(20)),

                      ValueListenableBuilder<Set<String>>(
                        valueListenable: _selection,
                        builder: (context, _, __) => AnimatedGradientButton(
                          label: 'Continue',
                          loading: _busy,
                          height: btnH,
                          enabled: _selection.hasEnough,
                          onPressed: _continue,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Center(
                        child: PressableTextButton(
                          label: 'Skip for now',
                          onPressed: _busy ? null : _skip,
                        ),
                      ),
                    ],
                  ),
                );
              },
            ),
          ),

          // the same shared header: Go Back | progress | Skip
          GoBackHeaderTab(
            goBackLabel: 'Go Back',
            onPressed: () {
              if (!_busy) Navigator.pop(context);
            },
            center: const StepProgressBar(step: 2, total: 4, previousStep: 1),
            actionLabel: 'Skip',
            onActionPressed: _busy ? null : _skip,
          ),
        ],
      ),
    );
  }
}
