import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:deer_bookclub_app/widgets/bookclub/club_list_status.dart';
import 'package:deer_bookclub_app/widgets/headers/footer.dart';
import 'package:deer_bookclub_app/widgets/headers/go_back_header_tab.dart';
import 'package:deer_bookclub_app/widgets/layout/screen_fit.dart';
import 'package:deer_bookclub_app/widgets/theme/app_colors.dart';

/// The page a list of settings sits on: picture and name on top, the groups,
/// and deleting it all at the bottom. Used for a person and for a bookclub.
class SettingsListPage extends StatelessWidget {
  final String pageName;

  /// Null while loading.
  final List<Widget>? children;
  final bool failed;
  final VoidCallback onRetry;
  final String failedTitle;

  const SettingsListPage({
    super.key,
    required this.pageName,
    required this.children,
    required this.failed,
    required this.onRetry,
    this.failedTitle = 'Couldn\'t load the settings',
  });

  @override
  Widget build(BuildContext context) => Scaffold(
        backgroundColor: context.colors.page,
        body: Stack(
          children: [
            SafeArea(
              child: SingleChildScrollView(
                padding: EdgeInsets.only(
                  // clears the header, with or without a status bar
                  top: (headerTop(context) +
                          85 -
                          MediaQuery.paddingOf(context).top)
                      .clamp(0.0, 125.0),
                  bottom: 20,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: children ??
                      [
                        failed
                            ? ClubListStatus(
                                title: failedTitle,
                                body: 'Check your connection and try again.',
                                actionLabel: 'Try again',
                                onAction: onRetry,
                              )
                            : const ClubListStatus(loading: true),
                      ],
                ),
              ),
            ),
            GoBackHeaderTab(
              pageName: pageName,
              goBackLabel: 'Go Back',
              onPressed: () => Navigator.pop(context),
            ),
          ],
        ),
      );
}

/// Picture with a pen on it, name and one line of text. Opens the page where
/// they are changed.
class SettingsFace extends StatelessWidget {
  final Widget avatar;
  final String name;
  final String line;
  final VoidCallback onTap;
  const SettingsFace({
    super.key,
    required this.avatar,
    required this.name,
    required this.line,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.fromLTRB(28, 0, 28, 30),
        child: Center(
          child: GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: onTap,
            child: Column(
              children: [
                Stack(
                  clipBehavior: Clip.none,
                  children: [
                    avatar,
                    Positioned(
                      right: 2,
                      bottom: 2,
                      child: Container(
                        width: 30,
                        height: 30,
                        alignment: Alignment.center,
                        decoration: BoxDecoration(
                          color: context.colors.card,
                          shape: BoxShape.circle,
                          boxShadow: [
                            BoxShadow(
                              color: Colors.black.withValues(alpha: 0.08),
                              blurRadius: 12,
                              offset: const Offset(0, 4),
                            ),
                          ],
                        ),
                        child: SvgPicture.asset('assets/svgs/edit.svg',
                            width: 18, height: 18),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 14),
                Text(name,
                    textAlign: TextAlign.center,
                    style: GoogleFonts.breeSerif(fontSize: 22, height: 1.15)),
                if (line.isNotEmpty) ...[
                  const SizedBox(height: 4),
                  Text(line,
                      textAlign: TextAlign.center,
                      style: GoogleFonts.figtree(
                          fontSize: 14, color: context.colors.textSoft)),
                ],
              ],
            ),
          ),
        ),
      );
}

/// Deleting the account or the bookclub, at the very bottom.
class SettingsDelete extends StatelessWidget {
  final String description;
  final String link;
  final VoidCallback onTap;
  const SettingsDelete({
    super.key,
    required this.description,
    required this.link,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.symmetric(horizontal: 30),
        child: Footer(
            description: description, link: link, spacing: 14, onTap: onTap),
      );
}
