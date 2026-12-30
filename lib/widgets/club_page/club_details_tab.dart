import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import 'package:deer_bookclub_app/models/club_draft.dart';
import 'package:deer_bookclub_app/models/discovery_options.dart';
import 'package:deer_bookclub_app/models/interest_catalog.dart';
import 'package:deer_bookclub_app/services/social_links.dart';
import 'package:deer_bookclub_app/services/social_links_service.dart';
import 'package:deer_bookclub_app/widgets/club_page/club_section.dart';
import 'package:deer_bookclub_app/widgets/social/social_widgets.dart';
import 'package:deer_bookclub_app/widgets/theme/app_colors.dart';

/// The club's links as a row of app icons. A tap opens the link.
class ClubLinksSection extends StatelessWidget {
  final List<SocialLink> links;

  /// Opens the list to add and change links. Owner and admins only.
  final VoidCallback? onManage;
  const ClubLinksSection({super.key, required this.links, this.onManage});

  Future<void> _open(BuildContext context, SocialLink l) async {
    if (await SocialLinks.open(l.url) || !context.mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Could not open the link.')),
    );
  }

  Widget _tile(BuildContext context, Widget badge, String label, VoidCallback onTap) =>
      GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: SizedBox(
          width: 74,
          child: Column(
            children: [
              badge,
              const SizedBox(height: 7),
              Text(label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: GoogleFonts.figtree(fontSize: 12.5, color: context.colors.inkSoft)),
            ],
          ),
        ),
      );

  @override
  Widget build(BuildContext context) {
    final manage = onManage;
    if (links.isEmpty && manage == null) return const SizedBox.shrink();
    return ClubSection(
      title: 'Social media',
      action: manage != null && links.isNotEmpty ? 'Edit' : null,
      onAction: manage,
      wide: true,
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: kClubSide - 9),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            for (final l in links)
              _tile(context, 
                  SocialBadge(info: l.info, size: 56),
                  // the club's own name for it tells two Discords apart
                  (l.label ?? '').isEmpty ? l.title : l.label!,
                  () => _open(context, l)),
            if (links.isEmpty)
              _tile(context, 
                Container(
                  width: 56,
                  height: 56,
                  decoration: BoxDecoration(
                    color: context.colors.pinkTint,
                    borderRadius: BorderRadius.circular(56 / 3),
                  ),
                  child: Icon(Icons.add_rounded, color: context.colors.accent),
                ),
                'Add a link',
                manage!,
              ),
          ],
        ),
      ),
    );
  }
}

/// The rules written out, with big numbers. Long lists end in "See all".
class ClubRulesSection extends StatelessWidget {
  final List<String> rules;
  final VoidCallback onSeeAll;
  const ClubRulesSection(
      {super.key, required this.rules, required this.onSeeAll});

  static const _shown = 4;

  @override
  Widget build(BuildContext context) {
    final long = rules.length > _shown;
    return ClubSection(
      title: 'House rules',
      action: long ? 'See all ${rules.length}' : null,
      onAction: onSeeAll,
      child: Column(
        children: [
          for (final (i, rule) in rules.take(_shown).indexed)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 7),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.baseline,
                textBaseline: TextBaseline.alphabetic,
                children: [
                  SizedBox(
                    width: 30,
                    child: Text('${i + 1}',
                        style: GoogleFonts.breeSerif(
                            fontSize: 21, color: context.colors.accent)),
                  ),
                  Expanded(
                    child: Text(rule,
                        style: GoogleFonts.figtree(
                            fontSize: 14.5, height: 1.35, color: context.colors.ink)),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}

/// Who can join, language and region, when it started, and what it reads.
class ClubAboutSection extends StatelessWidget {
  final Map<String, dynamic> club;
  const ClubAboutSection({super.key, required this.club});

  static const _months = [
    'January', 'February', 'March', 'April', 'May', 'June', 'July', //
    'August', 'September', 'October', 'November', 'December',
  ];

  Widget _line(BuildContext context, IconData icon, String text) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 6),
        child: Row(
          children: [
            Icon(icon, size: 20, color: context.colors.inkSoft),
            const SizedBox(width: 12),
            Expanded(
              child: Text(text,
                  style: GoogleFonts.figtree(fontSize: 14.5, color: context.colors.ink)),
            ),
          ],
        ),
      );

  @override
  Widget build(BuildContext context) {
    // a copy saved on the phone by an older version has no privacy in it
    final private = club['is_private'] as bool?;
    final access = private == null
        ? null
        : ClubAccess(
            isPrivate: private,
            approvalRequired: club['approval_required'] != false,
          );
    final language = languageLabel(club['language'] as String?);
    final made = DateTime.tryParse((club['created_at'] as String?) ?? '');
    final interests = [
      for (final id in (club['interests'] as List?) ?? const [])
        ?InterestCatalog.byId[id]?.label,
    ];

    return ClubSection(
      title: 'About',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (access != null)
            _line(context, 
                access.isPrivate
                    ? Icons.lock_outline_rounded
                    : Icons.public_rounded,
                access.label),
          if (language != null)
            _line(context, Icons.language_rounded,
                '$language, ${locationLabel(club['country'] as String?)}'),
          if (made != null)
            _line(context, Icons.cake_outlined,
                'Started in ${_months[made.month - 1]} ${made.year}'),
          if (interests.isNotEmpty) ...[
            const SizedBox(height: 10),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final i in interests)
                  Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                    decoration: BoxDecoration(
                      color: context.colors.pinkTint,
                      borderRadius: BorderRadius.circular(999),
                    ),
                    child: Text(i,
                        style: GoogleFonts.figtree(
                            fontSize: 13, color: context.colors.accentDeep)),
                  ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}
