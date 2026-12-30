import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:deer_bookclub_app/models/club_draft.dart';
import 'package:deer_bookclub_app/widgets/bookclub/club_links_editor.dart';
import 'package:deer_bookclub_app/widgets/buttons/animated_gradient_button.dart';
import 'package:deer_bookclub_app/widgets/buttons/pressable_text_button.dart';
import 'package:deer_bookclub_app/widgets/cards/option_card.dart';
import 'package:deer_bookclub_app/widgets/common/tap_target.dart';
import 'package:deer_bookclub_app/widgets/layout/step_page.dart';
import 'package:deer_bookclub_app/widgets/theme/brand_colors.dart';
import 'create_club_flow.dart';

/// Create a bookclub, step 2: where members talk. Shows every link on the page
/// and opens the usual popup to add or edit one.
class ClubSocialsPage extends StatefulWidget {
  final ClubDraft draft;
  const ClubSocialsPage({super.key, required this.draft});

  @override
  State<ClubSocialsPage> createState() => _ClubSocialsPageState();
}

class _ClubSocialsPageState extends State<ClubSocialsPage>
    with ClubLinksState {
  @override
  String get linksClubId => widget.draft.id!;
  @override
  String get linksClubName => widget.draft.name;

  void _next() => openNextClubStep(context, widget.draft, ClubStep.socials);

  /// No links yet: ask once before moving on.
  Future<void> _skip() async {
    if (links.isNotEmpty) return _next();
    final add = await showNoLinksSheet(context);
    if (!mounted || add == null) return;
    add ? await openLinkSheet(pick: true) : _next();
  }

  @override
  Widget build(BuildContext context) {
    final d = widget.draft;
    final has = links.isNotEmpty;
    return StepPage(
      eyebrow: 'Social media',
      title: 'Where will your members talk?',
      subtitle:
          'There\'s no group chat inside Deer Bookclub, so add the places where your bookclub can chat and stay in touch.',
      step: d.number(ClubStep.socials),
      total: d.total,
      buttonLabel: has ? 'Continue' : 'Add a link',
      onButton: has ? _next : () => openLinkSheet(pick: true),
      secondaryLabel: has ? 'Add another link' : 'Skip for now',
      onSecondary: has ? () => openLinkSheet(pick: true) : _skip,
      onSkip: _skip,
      children: [
        ClubLinksEditor(
          links: links,
          onEdit: (l) => openLinkSheet(edit: l),
          onAdd: (platform) => openLinkSheet(add: platform),
        ),
      ],
    );
  }
}

/// "Are you sure?" before going on without any links.
/// true = add a link, false = continue without, null = closed.
Future<bool?> showNoLinksSheet(BuildContext context) {
  return showModalBottomSheet<bool>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    backgroundColor: Colors.white,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(26)),
    ),
    builder: (context) => SafeArea(
      left: false,
      right: false,
      top: false,
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(22, 18, 22, 8),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const IconTile(icon: Icons.forum_rounded, size: 46),
                const Spacer(),
                TapTarget(
                  onTap: () => Navigator.pop(context),
                  child: const Icon(Icons.close_rounded, color: kBrandPink),
                ),
              ],
            ),
            const SizedBox(height: 14),
            Text('Are you sure? How else will your members talk?',
                style: GoogleFonts.breeSerif(fontSize: 24, height: 1.2)),
            const SizedBox(height: 10),
            Text(
              'Members can read together and leave comments inside a book, but there\'s no place for general conversation. A WhatsApp group or Discord server keeps everyone close, and it only takes a minute.',
              style: GoogleFonts.figtree(
                  fontSize: 15, height: 1.45, color: const Color(0xFF6E6E6E)),
            ),
            const SizedBox(height: 22),
            AnimatedGradientButton(
              label: 'Add a link',
              onPressed: () => Navigator.pop(context, true),
            ),
            Center(
              child: PressableTextButton(
                label: 'Continue without links',
                onPressed: () => Navigator.pop(context, false),
              ),
            ),
          ],
        ),
      ),
    ),
  );
}
