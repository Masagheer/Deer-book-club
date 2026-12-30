import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:deer_bookclub_app/services/social_links.dart';
import 'package:deer_bookclub_app/services/social_links_service.dart';
import 'package:deer_bookclub_app/widgets/Fields/field_label.dart';
import 'package:deer_bookclub_app/widgets/social/chat_guide.dart';
import 'package:deer_bookclub_app/widgets/social/social_widgets.dart';
import 'package:deer_bookclub_app/widgets/theme/app_colors.dart';

/// Loads a club's links and opens the usual popup to add or edit one. Shared by
/// the onboarding step and the settings page; each has its own buttons around
/// [ClubLinksEditor]. Changes are saved right away.
mixin ClubLinksState<T extends StatefulWidget> on State<T> {
  String get linksClubId;
  String get linksClubName;

  List<SocialLink> links = [];

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      final fresh = await SocialLinksService.load(linksClubId);
      if (mounted) setState(() => links = fresh);
    } catch (e) {
      debugPrint('CLUB SOCIALS LOAD ERROR: $e');
    }
  }

  Future<void> openLinkSheet(
          {bool pick = false, SocialPlatform? add, SocialLink? edit}) =>
      showSocialSheet(
        context,
        pick: pick,
        add: add,
        edit: edit,
        bookclubId: linksClubId,
        bookclubName: linksClubName,
        initial: links,
        canManage: true,
        onChanged: (changed) {
          if (mounted) setState(() => links = changed);
        },
      );
}

/// The links a club has, and guides for making a group chat.
class ClubLinksEditor extends StatelessWidget {
  final List<SocialLink> links;
  final ValueChanged<SocialLink> onEdit;
  final ValueChanged<SocialPlatform> onAdd;
  const ClubLinksEditor({
    super.key,
    required this.links,
    required this.onEdit,
    required this.onAdd,
  });

  @override
  Widget build(BuildContext context) {
    final has = links.isNotEmpty;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (has) ...[
          FieldLabel(links.length == 1 ? '1 link' : '${links.length} links'),
          const SizedBox(height: 8),
          for (final l in links)
            Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: SocialLinkCard(link: l, onEdit: () => onEdit(l)),
            ),
          const SizedBox(height: 14),
        ],
        FieldLabel(has ? 'Need a group chat too?' : 'No group chat yet? Make one'),
        const SizedBox(height: 8),
        for (final g in ChatGuideInfo.all)
          Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: ChatGuideCard(guide: g, onAddLink: () => onAdd(g.platform)),
          ),
        const SizedBox(height: 4),
        Text(
          'Instagram, TikTok, Telegram, Goodreads or any other link works too.',
          style: GoogleFonts.figtree(fontSize: 13, color: context.colors.textHint),
        ),
      ],
    );
  }
}
