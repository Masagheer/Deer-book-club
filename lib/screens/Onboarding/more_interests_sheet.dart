import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:deer_bookclub_app/models/interest_catalog.dart';
import 'package:deer_bookclub_app/widgets/buttons/animated_gradient_button.dart';
import 'package:deer_bookclub_app/widgets/buttons/selectable_chip.dart';
import 'package:deer_bookclub_app/widgets/common/tap_target.dart';
import 'package:deer_bookclub_app/widgets/theme/brand_colors.dart';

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
    backgroundColor: Colors.white,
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
                  color: const Color(0xFFDADDE1),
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
                        decoration: const BoxDecoration(
                          color: kSoftGrey,
                          shape: BoxShape.circle,
                        ),
                        child: const Icon(Icons.close_rounded,
                            size: 20, color: Colors.black),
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
                  colors: [Colors.white.withValues(alpha: 0), Colors.white],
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