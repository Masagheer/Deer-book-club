import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:deer_bookclub_app/models/club_draft.dart';
import 'package:deer_bookclub_app/models/discovery_options.dart';
import 'package:deer_bookclub_app/models/interest_catalog.dart';
import 'package:deer_bookclub_app/widgets/avatars/club_avatar.dart';
import 'package:deer_bookclub_app/widgets/theme/app_colors.dart';

String membersLabel(int n) => '$n ${n == 1 ? 'member' : 'members'}';

/// "Public · 12 members · English · Bahrain"
String clubFacts(ClubPreview c) => [
      c.isPrivate ? 'Private' : 'Public',
      membersLabel(c.memberCount),
      if (languageLabel(c.language) != null) languageLabel(c.language)!,
      if (c.country != null) locationLabel(c.country),
    ].join(' · ');

List<String> clubInterestLabels(ClubPreview c) => [
      for (final id in c.interests)
        if (InterestCatalog.byId[id] != null) InterestCatalog.byId[id]!.label,
    ];

/// Small gradient button used inside cards.
class MiniGradientButton extends StatelessWidget {
  final String label;
  final bool muted; // grey, e.g. "Requested"
  final bool loading;
  final VoidCallback? onTap;
  final double? width;
  const MiniGradientButton({
    super.key,
    required this.label,
    this.onTap,
    this.muted = false,
    this.loading = false,
    this.width,
  });

  @override
  Widget build(BuildContext context) => Semantics(
        button: true,
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: loading ? null : onTap,
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 200),
            height: 38,
            width: width,
            padding: const EdgeInsets.symmetric(horizontal: 16),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(10),
              gradient: LinearGradient(
                colors: muted
                    ? [context.colors.softFill, context.colors.softFill]
                    : [
                        context.colors.brand,
                        context.colors.brand,
                        context.colors.tone(const Color(0xFFF4A3B3))
                      ],
              ),
            ),
            child: Center(
              widthFactor: 1,
              child: loading
                  ? const SizedBox(
                      width: 16,
                      height: 16,
                      child: CircularProgressIndicator(
                          strokeWidth: 2, color: Colors.white),
                    )
                  : Text(label,
                      style: GoogleFonts.figtree(
                          fontSize: 13.5,
                          fontWeight: FontWeight.w600,
                          color: muted ? context.colors.textHint : Colors.white)),
            ),
          ),
        ),
      );
}

class _Tag extends StatelessWidget {
  final String text;
  const _Tag(this.text);
  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
        decoration: BoxDecoration(
            color: context.colors.pinkTint, borderRadius: BorderRadius.circular(8)),
        child: Text(text,
            style: GoogleFonts.figtree(fontSize: 12, color: context.colors.accent)),
      );
}

/// Full-width club card (search results and lists).
class ClubResultCard extends StatelessWidget {
  final ClubPreview club;
  final VoidCallback onTap;
  final bool selected;
  const ClubResultCard({
    super.key,
    required this.club,
    required this.onTap,
    this.selected = false,
  });

  @override
  Widget build(BuildContext context) {
    final tags = clubInterestLabels(club).take(3).toList();
    final grey = GoogleFonts.figtree(fontSize: 13, color: context.colors.textHint);
    final note = club.isMember
        ? 'You\'re a member'
        : club.isPending
            ? 'Request sent'
            : null;

    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        width: double.infinity,
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: selected ? context.colors.pinkTint : context.colors.card,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(
              color: selected ? context.colors.accent : context.colors.fieldBorder, width: 1.2),
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            ClubAvatar(imageUrl: club.imageUrl, size: 52),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(club.name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: GoogleFonts.breeSerif(fontSize: 17)),
                  const SizedBox(height: 2),
                  Text(clubFacts(club), style: grey),
                  if (club.readingTitle != null) ...[
                    const SizedBox(height: 4),
                    Text('Reading: ${club.readingTitle}',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: GoogleFonts.figtree(
                            fontSize: 13, color: context.colors.text)),
                  ],
                  if (tags.isNotEmpty) ...[
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 6,
                      runSpacing: 6,
                      children: [for (final t in tags) _Tag(t)],
                    ),
                  ],
                  if (note != null) ...[
                    const SizedBox(height: 8),
                    Text(note,
                        style: GoogleFonts.figtree(
                            fontSize: 13,
                            fontWeight: FontWeight.w600,
                            color: club.isMember ? context.colors.success : context.colors.accent)),
                  ],
                ],
              ),
            ),
            const SizedBox(width: 6),
            Padding(
              padding: EdgeInsets.only(top: 14),
              child: Icon(Icons.chevron_right_rounded, color: context.colors.textHint),
            ),
          ],
        ),
      ),
    );
  }
}

/// Tall card for the two best matches at the top of discovery.
class ClubSpotlightCard extends StatelessWidget {
  final ClubPreview club;
  final VoidCallback onTap;
  static const height = 212.0;
  const ClubSpotlightCard({super.key, required this.club, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final tags = clubInterestLabels(club).take(2).join(' · ');
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: onTap,
      child: Container(
        height: height,
        padding: const EdgeInsets.fromLTRB(12, 16, 12, 12),
        decoration: BoxDecoration(
          color: context.colors.card,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: context.colors.fieldBorder, width: 1.2),
        ),
        child: Column(
          children: [
            ClubAvatar(imageUrl: club.imageUrl, size: 76),
            const SizedBox(height: 10),
            Text(club.name,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: GoogleFonts.breeSerif(fontSize: 16)),
            const SizedBox(height: 2),
            Text(tags.isEmpty ? membersLabel(club.memberCount) : tags,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: GoogleFonts.figtree(fontSize: 12.5, color: context.colors.textHint)),
            const Spacer(),
            MiniGradientButton(
              label: club.isPending ? 'Request sent' : 'View',
              muted: club.isPending,
              width: double.infinity,
              onTap: onTap,
            ),
          ],
        ),
      ),
    );
  }
}
