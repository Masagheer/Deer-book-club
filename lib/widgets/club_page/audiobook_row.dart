import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:google_fonts/google_fonts.dart';

import 'package:deer_bookclub_app/services/audiobook_link.dart';
import 'package:deer_bookclub_app/widgets/theme/app_colors.dart';

const kAudiobookIcon = 'assets/svgs/audiobook-icon.svg';

/// Under the book's chapters and pages, in the same style: opens the website
/// where members can listen to it. Only shown when a link is attached.
class AudiobookRow extends StatelessWidget {
  final String url;
  const AudiobookRow(this.url, {super.key});

  Future<void> _open(BuildContext context) async {
    if (await AudiobookLink.open(url) || !context.mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Couldn\'t open the audiobook.')));
  }

  @override
  Widget build(BuildContext context) {
    final faint = context.colors.textFaint;
    return Semantics(
      button: true,
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: () => _open(context),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              SvgPicture.asset(kAudiobookIcon, width: 17),
              const SizedBox(width: 10),
              Flexible(
                child: Column(
                  children: [
                    Text('Audiobook', style: GoogleFonts.breeSerif(fontSize: 17)),
                    Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Flexible(
                          child: Text(
                            'Listen on ${AudiobookLink.siteName(url)}',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: GoogleFonts.figtree(fontSize: 13, color: faint),
                          ),
                        ),
                        const SizedBox(width: 3),
                        Icon(Icons.arrow_outward_rounded, size: 14, color: faint),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
