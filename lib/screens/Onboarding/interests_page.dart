import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../homepage.dart';
import 'more_interests_sheet.dart';
import 'package:deer_bookclub_app/models/interest_catalog.dart';
import 'package:deer_bookclub_app/services/network_guard.dart';
import 'package:deer_bookclub_app/services/profile_service.dart';
import 'package:deer_bookclub_app/widgets/animations/staggered_entrance.dart';
import 'package:deer_bookclub_app/widgets/buttons/animated_gradient_button.dart';
import 'package:deer_bookclub_app/widgets/buttons/pressable_text_button.dart';
import 'package:deer_bookclub_app/widgets/buttons/selectable_chip.dart';
import 'package:deer_bookclub_app/widgets/headers/go_back_header_tab.dart';
import 'package:deer_bookclub_app/widgets/headers/step_progress_bar.dart';
import 'package:deer_bookclub_app/widgets/theme/brand_colors.dart';

/// Onboarding — Step 2 of 4: "What do you love to read?"
class InterestsPage extends StatefulWidget {
  const InterestsPage({super.key});

  @override
  State<InterestsPage> createState() => _InterestsPageState();
}

class _InterestsPageState extends State<InterestsPage>
    with SingleTickerProviderStateMixin {
  static const _headerClear = 52.0;
  static const minPicks = 3;
  static const maxPicks = 12;

  /// Selected ids, in the order they were picked.
  final ValueNotifier<Set<String>> _picked =
      ValueNotifier<Set<String>>(<String>{});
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
    _picked.dispose();
    super.dispose();
  }

  void _snack(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context)
      ..clearSnackBars()
      ..showSnackBar(SnackBar(content: Text(message)));
  }

  /// Returns true when the tap changed the selection.
  bool _toggle(String id) {
    final next = Set<String>.of(_picked.value);
    if (next.contains(id)) {
      next.remove(id);
    } else {
      if (next.length >= maxPicks) {
        _snack('You can pick up to $maxPicks.');
        return false;
      }
      next.add(id);
    }
    _picked.value = next;
    return true;
  }

  Future<void> _continue() async {
    if (_busy || _picked.value.length < minPicks) return;
    setState(() => _busy = true);
    try {
      final online = await NetworkGuard.ensureOnline(
        context,
        message: 'You\'re not connected to the internet.',
      );
      if (!online || !mounted) return;

      await ProfileService.saveInterests(_picked.value.toList());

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

  /// TODO: replace HomePage with Onboarding Step 3 once it exists, using
  /// Navigator.push(context, SlideRoute(page: const Step3Page())).
  void _goToNextStep() {
    Navigator.pushAndRemoveUntil(
      context,
      MaterialPageRoute(builder: (context) => const HomePage()),
      (route) => false,
    );
  }

  Widget _enter(double start, double end, Widget child) =>
      StaggeredEntrance(parent: _intro, start: start, end: end, child: child);

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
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
                            color: Colors.black,
                          ),
                        ),
                      ),
                      const SizedBox(height: 8),
                      _enter(
                        0.06,
                        0.46,
                        Text(
                          'Pick at least $minPicks. We\'ll use this to suggest clubs and people to follow.',
                          style: GoogleFonts.figtree(
                            fontSize: 15,
                            color: const Color(0xFF7C7C7C),
                          ),
                        ),
                      ),
                      SizedBox(height: g(18)),

                      // chips (scrolls only if a LOT of extras get picked)
                      Expanded(
                        child: ValueListenableBuilder<Set<String>>(
                          valueListenable: _picked,
                          builder: (context, selected, _) {
                            // popular ones, then extras picked in the overlay
                            final extras = selected
                                .where((id) => !InterestCatalog.isPopular(id))
                                .toList();

                            final chips = <Widget>[];
                            var i = 0;
                            for (final item in InterestCatalog.popular) {
                              final start = (0.12 + i * 0.03).clamp(0.0, 0.62);
                              chips.add(_enter(
                                start,
                                start + 0.38,
                                SelectableChip(
                                  key: ValueKey(item.id),
                                  label: item.label,
                                  height: chipH,
                                  horizontalPadding: 16,
                                  selected: selected.contains(item.id),
                                  onTap: () {
                                    HapticFeedback.selectionClick();
                                    _toggle(item.id);
                                  },
                                ),
                              ));
                              i++;
                            }
                            for (final id in extras) {
                              final item = InterestCatalog.byId[id];
                              if (item == null) continue;
                              chips.add(
                                TweenAnimationBuilder<double>(
                                  key: ValueKey('extra-$id'),
                                  tween: Tween(begin: 0, end: 1),
                                  duration: const Duration(milliseconds: 260),
                                  curve: Curves.easeOutBack,
                                  builder: (context, t, child) =>
                                      Transform.scale(
                                    scale: 0.8 + 0.2 * t,
                                    child: Opacity(
                                      opacity: t.clamp(0.0, 1.0),
                                      child: child,
                                    ),
                                  ),
                                  child: SelectableChip(
                                    label: item.label,
                                    height: chipH,
                                    horizontalPadding: 16,
                                    selected: true,
                                    onTap: () {
                                      HapticFeedback.selectionClick();
                                      _toggle(id);
                                    },
                                  ),
                                ),
                              );
                            }
                            chips.add(_enter(
                              0.55,
                              0.95,
                              SelectableChip(
                                key: const ValueKey('more'),
                                label: 'More +',
                                height: chipH,
                                horizontalPadding: 16,
                                selected: false,
                                accent: true,
                                onTap: () => showMoreInterestsSheet(
                                  context,
                                  picked: _picked,
                                  onToggle: _toggle,
                                ),
                              ),
                            ));

                            return SingleChildScrollView(
                              physics: const ClampingScrollPhysics(),
                              child: Wrap(
                                spacing: 10,
                                runSpacing: g(10),
                                children: chips,
                              ),
                            );
                          },
                        ),
                      ),

                      // "4 picked"
                      Center(
                        child: ValueListenableBuilder<Set<String>>(
                          valueListenable: _picked,
                          builder: (context, selected, _) {
                            final n = selected.length;
                            final ok = n >= minPicks;
                            return AnimatedDefaultTextStyle(
                              duration: const Duration(milliseconds: 200),
                              style: GoogleFonts.figtree(
                                fontSize: 15,
                                fontWeight: FontWeight.w600,
                                color: ok ? kBrandPink : kHintGrey,
                              ),
                              child: Text(
                                n == 0
                                    ? 'Pick $minPicks to continue'
                                    : (ok
                                        ? '$n picked'
                                        : '$n picked · ${minPicks - n} more'),
                              ),
                            );
                          },
                        ),
                      ),
                      SizedBox(height: g(14)),

                      ValueListenableBuilder<Set<String>>(
                        valueListenable: _picked,
                        builder: (context, selected, _) =>
                            AnimatedGradientButton(
                          label: 'Continue',
                          loading: _busy,
                          height: btnH,
                          enabled: selected.length >= minPicks,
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