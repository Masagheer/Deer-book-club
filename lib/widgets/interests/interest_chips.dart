import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:deer_bookclub_app/models/interest_catalog.dart';
import 'package:deer_bookclub_app/widgets/animations/staggered_entrance.dart';
import 'package:deer_bookclub_app/widgets/buttons/animated_gradient_button.dart';
import 'package:deer_bookclub_app/widgets/buttons/selectable_chip.dart';
import 'package:deer_bookclub_app/widgets/common/tap_target.dart';
import 'package:deer_bookclub_app/widgets/theme/app_colors.dart';

// Everything for the interests picker lives in THIS file:
//   InterestChips, InterestCounter, toggleInterest, showMoreInterestsSheet

/// The popular interests + anything extra picked in the overlay + "More +".
/// Used by onboarding step 2 AND account settings (same look, same rules).
/// Pass [entrance] to stagger the chips in (onboarding does).
class InterestChips extends StatelessWidget {
  final InterestSelection selection;
  final double chipHeight;
  final double spacing;
  final double runSpacing;
  final Animation<double>? entrance;

  const InterestChips({
    super.key,
    required this.selection,
    this.chipHeight = 44,
    this.spacing = 10,
    this.runSpacing = 10,
    this.entrance,
  });

  Widget _staggered(double start, double end, Widget child) {
    final parent = entrance;
    if (parent == null) return child;
    return StaggeredEntrance(parent: parent, start: start, end: end, child: child);
  }

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<Set<String>>(
      valueListenable: selection,
      builder: (context, selected, _) {
        final extras =
            selected.where((id) => !InterestCatalog.isPopular(id)).toList();

        final chips = <Widget>[];
        var i = 0;
        for (final item in InterestCatalog.popular) {
          final start = (0.12 + i * 0.03).clamp(0.0, 0.62);
          chips.add(_staggered(
            start,
            start + 0.38,
            SelectableChip(
              key: ValueKey(item.id),
              label: item.label,
              height: chipHeight,
              horizontalPadding: 16,
              selected: selected.contains(item.id),
              onTap: () => toggleInterest(context, selection, item.id),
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
              builder: (context, t, child) => Transform.scale(
                scale: 0.8 + 0.2 * t,
                child: Opacity(opacity: t.clamp(0.0, 1.0), child: child),
              ),
              child: SelectableChip(
                label: item.label,
                height: chipHeight,
                horizontalPadding: 16,
                selected: true,
                onTap: () => toggleInterest(context, selection, id),
              ),
            ),
          );
        }

        chips.add(_staggered(
          0.55,
          0.95,
          SelectableChip(
            key: const ValueKey('more'),
            label: 'More +',
            height: chipHeight,
            horizontalPadding: 16,
            selected: false,
            accent: true,
            onTap: () => showMoreInterestsSheet(context, selection: selection),
          ),
        ));

        return Wrap(spacing: spacing, runSpacing: runSpacing, children: chips);
      },
    );
  }
}

/// "4 picked" / "2 picked · 1 more" line.
class InterestCounter extends StatelessWidget {
  final InterestSelection selection;
  final String emptyText;

  const InterestCounter({
    super.key,
    required this.selection,
    this.emptyText = 'Pick 3 to continue',
  });

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<Set<String>>(
      valueListenable: selection,
      builder: (context, selected, _) {
        final n = selected.length;
        final ok = n >= InterestSelection.min;
        return AnimatedDefaultTextStyle(
          duration: const Duration(milliseconds: 200),
          style: GoogleFonts.figtree(
            fontSize: 15,
            fontWeight: FontWeight.w600,
            color: ok ? context.colors.accent : context.colors.textHint,
          ),
          child: Text(
            n == 0
                ? emptyText
                : (ok
                    ? '$n picked'
                    : '$n picked · ${InterestSelection.min - n} more'),
          ),
        );
      },
    );
  }
}

/// Toggles an interest with a tiny haptic tick and a message at the cap.
void toggleInterest(
    BuildContext context, InterestSelection selection, String id) {
  HapticFeedback.selectionClick();
  if (!selection.toggle(id)) {
    ScaffoldMessenger.of(context)
      ..clearSnackBars()
      ..showSnackBar(SnackBar(
        content: Text('You can pick up to ${InterestSelection.max}.'),
      ));
  }
}

/// "More" overlay: every extra genre / trope / vibe, grouped in sections.
/// It edits the same [selection] as the page behind it.
Future<void> showMoreInterestsSheet(
  BuildContext context, {
  required InterestSelection selection,
}) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    barrierColor: Colors.black.withValues(alpha: 0.35),
    clipBehavior: Clip.antiAlias,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(26)),
    ),
    builder: (_) => _MoreInterestsSheet(selection: selection),
  );
}

class _MoreInterestsSheet extends StatelessWidget {
  final InterestSelection selection;
  const _MoreInterestsSheet({required this.selection});

  @override
  Widget build(BuildContext context) {
    final bottomInset = MediaQuery.paddingOf(context).bottom;

    return FractionallySizedBox(
      heightFactor: 0.94,
      child: Stack(
        children: [
          Column(
            children: [
              const SizedBox(height: 10),
              Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: context.colors.handle,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
              const SizedBox(height: 10),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 14),
                child: Row(
                  children: [
                    TapTarget(
                      minSize: 48,
                      onTap: () => Navigator.of(context).pop(),
                      child: Container(
                        width: 38,
                        height: 38,
                        decoration: BoxDecoration(
                          color: context.colors.softFill,
                          shape: BoxShape.circle,
                        ),
                        child: Icon(Icons.close_rounded,
                            size: 20, color: context.colors.text),
                      ),
                    ),
                    Expanded(
                      child: Center(
                        child: Text(
                          'More to explore',
                          style: GoogleFonts.figtree(
                            fontSize: 16,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 48),
                  ],
                ),
              ),
              Expanded(
                child: SingleChildScrollView(
                  padding: EdgeInsets.fromLTRB(22, 8, 22, 130 + bottomInset),
                  child: ValueListenableBuilder<Set<String>>(
                    valueListenable: selection,
                    builder: (context, selected, _) => Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        for (final section in InterestCatalog.more) ...[
                          Padding(
                            padding: const EdgeInsets.only(top: 18, bottom: 10),
                            child: Text(
                              section.title,
                              style: GoogleFonts.breeSerif(fontSize: 19),
                            ),
                          ),
                          Wrap(
                            spacing: 8,
                            runSpacing: 8,
                            children: [
                              for (final item in section.items)
                                SelectableChip(
                                  label: item.label,
                                  height: 40,
                                  horizontalPadding: 14,
                                  selected: selected.contains(item.id),
                                  onTap: () =>
                                      toggleInterest(context, selection, item.id),
                                ),
                            ],
                          ),
                        ],
                      ],
                    ),
                  ),
                ),
              ),
            ],
          ),

          // floating Done button over a white fade
          Align(
            alignment: Alignment.bottomCenter,
            child: Container(
              padding: EdgeInsets.fromLTRB(22, 36, 22, 20 + bottomInset),
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [context.colors.sheet.withValues(alpha: 0), context.colors.sheet],
                  stops: const [0, 0.4],
                ),
              ),
              child: ValueListenableBuilder<Set<String>>(
                valueListenable: selection,
                builder: (context, selected, _) => AnimatedGradientButton(
                  label: selected.isEmpty
                      ? 'Done'
                      : 'Done · ${selected.length} picked',
                  onPressed: () => Navigator.of(context).pop(),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}