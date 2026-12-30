import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:deer_bookclub_app/widgets/goodreads/gr_widgets.dart';
import 'package:deer_bookclub_app/widgets/theme/app_colors.dart';

/// Loading, empty or failed state under a search or a list of clubs.
class ClubListStatus extends StatelessWidget {
  final bool loading;
  final String title;
  final String body;
  final String? actionLabel;
  final VoidCallback? onAction;
  const ClubListStatus({
    super.key,
    this.loading = false,
    this.title = '',
    this.body = '',
    this.actionLabel,
    this.onAction,
  });

  @override
  Widget build(BuildContext context) {
    if (loading) {
      return Padding(
        padding: EdgeInsets.all(48),
        child: Center(child: CircularProgressIndicator(color: context.colors.accent)),
      );
    }
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 40, horizontal: 16),
      child: Column(
        children: [
          Text(title,
              textAlign: TextAlign.center,
              style: GoogleFonts.breeSerif(fontSize: 20)),
          const SizedBox(height: 6),
          Text(body,
              textAlign: TextAlign.center,
              style: GoogleFonts.figtree(
                  fontSize: 14.5, height: 1.4, color: context.colors.textHint)),
          if (actionLabel != null) TextLink(actionLabel!, onTap: onAction),
        ],
      ),
    );
  }
}
