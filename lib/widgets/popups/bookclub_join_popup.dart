import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'package:deer_bookclub_app/screens/bookclub/bookclub_details_page.dart';
import 'package:deer_bookclub_app/services/bookclub_service.dart';
import 'package:deer_bookclub_app/services/format_date.dart';
import 'package:deer_bookclub_app/services/open_profile.dart';
import 'package:deer_bookclub_app/widgets/buttons/gradient_button.dart';
import 'package:deer_bookclub_app/widgets/avatars/user_avatar.dart';
import 'package:deer_bookclub_app/services/image_cache.dart';
import 'package:deer_bookclub_app/widgets/layout/screen_fit.dart';
import 'package:deer_bookclub_app/services/safety_service.dart';
import 'package:deer_bookclub_app/widgets/popups/report_sheet.dart';
import 'package:deer_bookclub_app/widgets/theme/app_colors.dart';

/// Members open the club page. Everyone else gets the join popup.
Future<void> openBookclub(BuildContext context, String bookclubId) async {
  Map<String, dynamic>? card;
  try {
    final rows = await Supabase.instance.client
        .rpc('get_bookclub_card', params: {'p_id': bookclubId});
    if ((rows as List).isNotEmpty) {
      card = Map<String, dynamic>.from(rows.first as Map);
    }
  } catch (e) {
    debugPrint('BOOKCLUB CARD ERROR: $e'); // offline: fall through to the page
  }

  if (!context.mounted) return;

  if (card == null || card['is_member'] == true) {
    await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => BookclubDetailsPage(bookclubId: bookclubId),
      ),
    );
    return;
  }

  await showModalBottomSheet(
    context: context,
    backgroundColor: Colors.transparent,
    isScrollControlled: true,
    isDismissible: true,
    enableDrag: true,
    builder: (_) => BookclubJoinPopup(club: card!),
  );
}

class BookclubJoinPopup extends StatefulWidget {
  final Map<String, dynamic> club;
  const BookclubJoinPopup({super.key, required this.club});

  @override
  State<BookclubJoinPopup> createState() => _BookclubJoinPopupState();
}

class _BookclubJoinPopupState extends State<BookclubJoinPopup> {
  late String? status = widget.club['request_status'] as String?;
  bool sending = false;

  bool get _isOpen => widget.club['approval_required'] == false;

  /// Joins right away when the club allows it, otherwise sends a request.
  Future<void> _join() async {
    if (sending) return;
    setState(() => sending = true);
    try {
      final id = widget.club['id'] as String;
      final result = await BookclubService.join(id);
      if (!mounted) return;
      if (result == 'not_found') throw Exception('bookclub is gone');
      if (result != 'pending') {
        // we're in: swap the popup for the club
        final nav = Navigator.of(context);
        nav.pop();
        nav.push(MaterialPageRoute(
            builder: (_) => BookclubDetailsPage(bookclubId: id)));
        return;
      }
      setState(() {
        status = 'pending';
        sending = false;
      });
    } catch (e) {
      debugPrint('JOIN REQUEST ERROR: $e');
      if (!mounted) return;
      setState(() => sending = false);
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Could not send join request.')),
      );
    }
  }

  Widget _stat(String number, String label) {
    return Column(
      children: [
        Text(number, style: GoogleFonts.breeSerif(fontSize: 20)),
        const SizedBox(height: 2),
        Text(label,
            style: GoogleFonts.figtree(
                fontSize: 14, color: context.colors.textFaint)),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final c = widget.club;
    final image = c['image_url'] as String?;
    final ownerAvatar = c['owner_avatar_url'] as String?;
    final bio = (c['bio'] as String?)?.trim() ?? '';
    final pending = status == 'pending';

    final screenWidth = pageWidth(context);
    final headerHeight = screenWidth * (66 / 402);

    return Stack(
      children: [
        // body
        Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            // curved header (same image as the delete popup)
            SizedBox(
              height: headerHeight,
              child: Image.asset(
                'assets/popup-curved-top.png',
                fit: BoxFit.fill,
                color: context.colors.sheet,
                width: double.infinity,
              ),
            ),

            // white content
            Container(
              width: double.infinity,
              color: context.colors.sheet,
              padding: const EdgeInsets.fromLTRB(28, 40, 28, 40),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    (c['name'] as String?) ?? '',
                    textAlign: TextAlign.center,
                    style: GoogleFonts.breeSerif(fontSize: 26),
                  ),
                  const SizedBox(height: 8),

                  // owner
                  GestureDetector(
                    behavior: HitTestBehavior.opaque,
                    onTap: () => openProfile(context, c['owner_id'] as String?),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        CircleAvatar(
                          radius: 14,
                          backgroundImage: avatarProvider(ownerAvatar),
                        ),
                        const SizedBox(width: 8),
                        Text((c['owner_username'] as String?) ?? 'Unknown',
                            style: GoogleFonts.breeSerif(fontSize: 15)),
                        const SizedBox(width: 6),
                        SvgPicture.asset('assets/svgs/badge.svg', width: 14),
                      ],
                    ),
                  ),

                  const SizedBox(height: 26),
                  Text(
                    bio.isEmpty ? 'No bio yet.' : bio,
                    textAlign: TextAlign.center,
                    style: GoogleFonts.breeSerif(fontSize: 15),
                  ),

                  const SizedBox(height: 34),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                    children: [
                      _stat('${c['completed_count'] ?? 0}', 'Completed'),
                      _stat('${c['member_count'] ?? 0}', 'Members'),
                      _stat(formatDate(c['created_at'] as String?), 'Created'),
                    ],
                  ),

                  const SizedBox(height: 30),
                  pending
                      ? IgnorePointer(
                          child: Opacity(
                            opacity: 0.65,
                            child: GradientButton(
                              label: 'Request Pending',
                              onPressed: () {},
                            ),
                          ),
                        )
                      : GradientButton(
                          label: sending
                              ? (_isOpen ? 'Joining...' : 'Sending...')
                              : (_isOpen ? 'Join Bookclub' : 'Request to Join'),
                          onPressed: _join,
                        ),
                ],
              ),
            ),
          ],
        ),

        // club picture (same placement as the delete popup, a bit bigger)
        Positioned(
          top: 0,
          left: 0,
          right: 0,
          child: Center(
            child: Container(
              width: 80,
              height: 80,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                border: Border.all(color: context.colors.sheet, width: 3),
              ),
              child: ClipOval(
                child: (image != null && image.isNotEmpty)
                    ? Image(
                        image: netImage(image),
                        fit: BoxFit.cover,
                        errorBuilder: (_, __, ___) => Image.asset(
                            'assets/default_bookclub.png',
                            fit: BoxFit.cover),
                      )
                    : Image.asset('assets/default_bookclub.png',
                        fit: BoxFit.cover),
              ),
            ),
          ),
        ),

        Positioned(
          top: 47,
          left: 17,
          child: IconButton(
            tooltip: 'Report bookclub',
            icon: const Icon(Icons.flag_outlined,
                size: 22, color: Color(0xFFA2A2A2)),
            onPressed: () => showReportSheet(context,
                kind: ReportKind.bookclub, id: c['id'] as String),
          ),
        ),

        // close button (same spot as the delete popup)
        Positioned(
          top: 52,
          right: 22,
          child: GestureDetector(
            onTap: () => Navigator.pop(context),
            child: Container(
              width: 38,
              height: 38,
              decoration: BoxDecoration(
                color: context.colors.softFill,
                shape: BoxShape.circle,
              ),
              child: Icon(Icons.close, size: 18, color: context.colors.textFaint),
            ),
          ),
        ),
      ],
    );
  }
}