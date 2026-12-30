import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:deer_bookclub_app/services/social_links.dart';
import 'package:deer_bookclub_app/widgets/animations/reveal.dart';
import 'package:deer_bookclub_app/widgets/buttons/secondary_button.dart';
import 'package:deer_bookclub_app/widgets/goodreads/gr_widgets.dart';
import 'package:deer_bookclub_app/widgets/social/social_widgets.dart';
import 'package:deer_bookclub_app/widgets/theme/app_colors.dart';

/// How to make a group chat for the club, one per app.
class ChatGuideInfo {
  final SocialPlatform platform;
  final String title;
  final String subtitle;
  final String openUrl;
  final List<String> steps;
  const ChatGuideInfo({
    required this.platform,
    required this.title,
    required this.subtitle,
    required this.openUrl,
    required this.steps,
  });

  static const whatsapp = ChatGuideInfo(
    platform: SocialPlatform.whatsapp,
    title: 'Make a WhatsApp group',
    subtitle: 'Easiest if your members already use it',
    openUrl: 'https://wa.me/',
    steps: [
      'Open WhatsApp, start a new chat and choose New group.',
      'Add a friend or two, name the group after your bookclub and create it.',
      'Open the group\'s info page and tap Invite via link.',
      'Copy the link, come back here and paste it.',
    ],
  );

  static const discord = ChatGuideInfo(
    platform: SocialPlatform.discord,
    title: 'Make a Discord server',
    subtitle: 'Best for bigger clubs, with a channel for each book',
    openUrl: 'https://discord.com/channels/@me',
    steps: [
      'Open Discord and tap the plus button to add a server.',
      'Choose Create My Own, then name it after your bookclub.',
      'Tap Invite, open the invite link\'s settings and set it to never expire.',
      'Copy the link, come back here and paste it.',
    ],
  );

  static const all = [whatsapp, discord];
}

/// Card that opens into a short guide, ending in "paste your link".
class ChatGuideCard extends StatefulWidget {
  final ChatGuideInfo guide;
  final bool initiallyOpen;
  final VoidCallback onAddLink;
  const ChatGuideCard({
    super.key,
    required this.guide,
    required this.onAddLink,
    this.initiallyOpen = false,
  });

  @override
  State<ChatGuideCard> createState() => _ChatGuideCardState();
}

class _ChatGuideCardState extends State<ChatGuideCard> {
  late bool _open = widget.initiallyOpen;

  @override
  Widget build(BuildContext context) {
    final g = widget.guide;
    final info = SocialLinks.info(g.platform);
    return TintCard(
      plain: true,
      padding: EdgeInsets.zero,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: () => setState(() => _open = !_open),
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: Row(
                children: [
                  SocialBadge(info: info, size: 42),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(g.title,
                            style: GoogleFonts.breeSerif(fontSize: 16)),
                        const SizedBox(height: 2),
                        Text(g.subtitle,
                            style: GoogleFonts.figtree(
                                fontSize: 13, color: context.colors.textSoft)),
                      ],
                    ),
                  ),
                  AnimatedRotation(
                    turns: _open ? 0.5 : 0,
                    duration: const Duration(milliseconds: 220),
                    child: Icon(Icons.keyboard_arrow_down_rounded,
                        color: context.colors.accent),
                  ),
                ],
              ),
            ),
          ),
          Reveal(
            show: _open,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(14, 2, 14, 14),
              child: Column(
                children: [
                  for (var i = 0; i < g.steps.length; i++)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 12),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Container(
                            width: 26,
                            height: 26,
                            alignment: Alignment.center,
                            decoration: BoxDecoration(
                                color: context.colors.pinkTint, shape: BoxShape.circle),
                            child: Text('${i + 1}',
                                style: GoogleFonts.breeSerif(
                                    fontSize: 13, color: context.colors.accent)),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Padding(
                              padding: const EdgeInsets.only(top: 3),
                              child: Text(g.steps[i],
                                  style: GoogleFonts.figtree(
                                      fontSize: 14, height: 1.35)),
                            ),
                          ),
                        ],
                      ),
                    ),
                  const SizedBox(height: 2),
                  SecondaryButton(
                    label: 'Open ${info.label}',
                    onPressed: () => SocialLinks.open(g.openUrl),
                  ),
                  TextLink('Paste my ${info.label} link',
                      onTap: widget.onAddLink),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
