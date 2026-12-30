import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:deer_bookclub_app/widgets/animations/staggered_entrance.dart';
import 'package:deer_bookclub_app/widgets/buttons/animated_gradient_button.dart';
import 'package:deer_bookclub_app/widgets/buttons/pressable_text_button.dart';
import 'package:deer_bookclub_app/widgets/goodreads/gr_widgets.dart';
import 'package:deer_bookclub_app/widgets/headers/go_back_header_tab.dart';
import 'package:deer_bookclub_app/widgets/headers/step_progress_bar.dart';
import 'package:deer_bookclub_app/widgets/layout/screen_fit.dart';
import 'package:deer_bookclub_app/widgets/theme/app_colors.dart';

/// The layout every full-page step shares: the header (with progress when
/// [total] is given), a heading, scrolling content that fades in, and the
/// gradient button (plus an optional text button) pinned to the bottom.
class StepPage extends StatefulWidget {
  final String? eyebrow;
  final String title;
  final String subtitle;
  final List<Widget> children;

  final int step;
  final int? total;

  final String? buttonLabel;
  final VoidCallback? onButton; // null = dimmed
  final bool busy;
  final String? secondaryLabel;
  final VoidCallback? onSecondary;
  final VoidCallback? onSkip; // header "Skip"; hidden when null
  final VoidCallback? onBack;

  const StepPage({
    super.key,
    this.eyebrow,
    required this.title,
    required this.subtitle,
    required this.children,
    this.step = 1,
    this.total,
    this.buttonLabel,
    this.onButton,
    this.busy = false,
    this.secondaryLabel,
    this.onSecondary,
    this.onSkip,
    this.onBack,
  });

  @override
  State<StepPage> createState() => _StepPageState();
}

class _StepPageState extends State<StepPage>
    with SingleTickerProviderStateMixin {
  /// Height of GoBackHeaderTab without the room above its buttons.
  static const _headerHeight = 67.0;

  late final AnimationController _intro = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1000),
  );

  @override
  void initState() {
    super.initState();
    Future.delayed(const Duration(milliseconds: 160), () {
      if (mounted) _intro.forward();
    });
  }

  @override
  void dispose() {
    _intro.dispose();
    super.dispose();
  }

  void _back() {
    if (widget.busy) return;
    final back = widget.onBack;
    back != null ? back() : Navigator.maybePop(context);
  }

  Widget _enter(int i, Widget child) {
    final start = (i * 0.07).clamp(0.0, 0.55);
    return StaggeredEntrance(
        parent: _intro, start: start, end: start + 0.45, child: child);
  }

  @override
  Widget build(BuildContext context) {
    final total = widget.total;
    final hasButton = widget.buttonLabel != null;
    final hasSecondary = widget.secondaryLabel != null;
    // The header is drawn from the very top of the screen, so phones with a
    // short status bar need more room below it.
    final headerRoom = math.max(
        kHeaderClear,
        headerTop(context) +
            _headerHeight +
            6 -
            MediaQuery.paddingOf(context).top);

    return PopScope(
      canPop: !widget.busy, // no leaving halfway through a save
      child: Scaffold(
        backgroundColor: context.colors.page,
        body: Stack(
          children: [
            SafeArea(
              child: GestureDetector(
                behavior: HitTestBehavior.translucent,
                onTap: () => FocusScope.of(context).unfocus(),
                child: Column(
                  children: [
                    Expanded(
                      child: SingleChildScrollView(
                        physics: const ClampingScrollPhysics(),
                        keyboardDismissBehavior:
                            ScrollViewKeyboardDismissBehavior.onDrag,
                        padding: EdgeInsets.fromLTRB(22, headerRoom, 22, 20),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            if (widget.eyebrow != null) ...[
                              _enter(0, Eyebrow(widget.eyebrow!)),
                              const SizedBox(height: 6),
                            ],
                            _enter(0, PageTitle(widget.title)),
                            const SizedBox(height: 8),
                            _enter(1, PageSubtitle(widget.subtitle)),
                            const SizedBox(height: 22),
                            for (var i = 0; i < widget.children.length; i++)
                              _enter(i + 2, widget.children[i]),
                          ],
                        ),
                      ),
                    ),
                    if (hasButton || hasSecondary)
                      Padding(
                        padding: EdgeInsets.fromLTRB(
                            22, 10, 22, hasSecondary ? 8 : 24),
                        child: Column(
                          children: [
                            if (hasButton)
                              AnimatedGradientButton(
                                label: widget.buttonLabel!,
                                loading: widget.busy,
                                enabled: widget.onButton != null,
                                onPressed: widget.onButton ?? () {},
                              ),
                            if (hasSecondary)
                              PressableTextButton(
                                label: widget.secondaryLabel!,
                                onPressed:
                                    widget.busy ? null : widget.onSecondary,
                              ),
                          ],
                        ),
                      ),
                  ],
                ),
              ),
            ),
            GoBackHeaderTab(
              goBackLabel: 'Go Back',
              onPressed: _back,
              center: total == null
                  ? null
                  : StepProgressBar(
                      step: widget.step,
                      total: total,
                      previousStep: widget.step - 1,
                      // the whole bar stays about 110px wide
                      segmentWidth: ((110 - 5 * (total - 1)) / total)
                          .clamp(6.0, 22.0)
                          .toDouble(),
                    ),
              actionLabel: widget.onSkip == null ? null : 'Skip',
              onActionPressed: widget.busy ? null : widget.onSkip,
            ),
          ],
        ),
      ),
    );
  }
}

/// Shows one short message, replacing any earlier one.
void showNote(BuildContext context, String message) {
  ScaffoldMessenger.of(context)
    ..clearSnackBars()
    ..showSnackBar(SnackBar(content: Text(message)));
}
