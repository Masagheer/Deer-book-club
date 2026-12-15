import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:deer_bookclub_app/services/social_links.dart';

class SocialLinksRow extends StatelessWidget {
  final List<String> links;
  const SocialLinksRow({super.key, required this.links});

  Future<void> _open(BuildContext context, String url) async {
    var ok = false;
    // re-validate so only http/https ever gets launched
    final clean = SocialLinks.normalize(url);
    if (clean != null) {
      try {
        ok = await launchUrl(Uri.parse(clean), mode: LaunchMode.externalApplication);
      } catch (_) {}
    }
    if (!ok && context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Could not open the link.')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Wrap(
      alignment: WrapAlignment.center,
      spacing: 12,
      runSpacing: 12,
      children: [
        for (final url in links)
          Builder(builder: (_) {
            final info = SocialLinks.info(SocialLinks.detect(url));
            return Tooltip(
              message: info.label,
              child: GestureDetector(
                onTap: () => _open(context, url),
                child: Container(
                  width: 46,
                  height: 46,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: info.color.withOpacity(0.1),
                  ),
                  child: Center(child: info.icon(22)),
                ),
              ),
            );
          }),
      ],
    );
  }
}