import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'package:deer_bookclub_app/screens/bookclub/bookclub_details_page.dart';
import 'package:deer_bookclub_app/services/format_date.dart';
import 'package:deer_bookclub_app/services/open_profile.dart';
import 'package:deer_bookclub_app/widgets/buttons/gradient_button.dart';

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

  Future<void> _requestToJoin() async {
    if (sending) return;
    setState(() => sending = true);
    try {
      await Supabase.instance.client.rpc('request_to_join',
          params: {'p_bookclub_id': widget.club['id']});
      if (!mounted) return;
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
                fontSize: 14, color: const Color(0xFFA2A2A2))),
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

    return SafeArea(
      top: false,
      child: SingleChildScrollView(
        child: Stack(
          clipBehavior: Clip.none,
          alignment: Alignment.topCenter,
          children: [
            // white card
            Container(
              margin: const EdgeInsets.only(top: 50),
              padding: const EdgeInsets.fromLTRB(24, 66, 24, 28),
              decoration: const BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.vertical(top: Radius.circular(32)),
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    (c['name'] as String?) ?? '',
                    textAlign: TextAlign.center,
                    style: GoogleFonts.breeSerif(fontSize: 24),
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
                          radius: 12,
                          backgroundImage:
                              (ownerAvatar != null && ownerAvatar.isNotEmpty)
                                  ? NetworkImage(ownerAvatar)
                                  : const AssetImage('assets/pfp.png')
                                      as ImageProvider,
                        ),
                        const SizedBox(width: 8),
                        Text((c['owner_username'] as String?) ?? 'Unknown',
                            style: GoogleFonts.breeSerif(fontSize: 14)),
                        const SizedBox(width: 6),
                        SvgPicture.asset('assets/svgs/badge.svg', width: 13),
                      ],
                    ),
                  ),

                  const SizedBox(height: 22),
                  Text(
                    bio.isEmpty ? 'No bio yet.' : bio,
                    textAlign: TextAlign.center,
                    style: GoogleFonts.breeSerif(fontSize: 14),
                  ),

                  const SizedBox(height: 30),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                    children: [
                      _stat('${c['completed_count'] ?? 0}', 'Completed'),
                      _stat('${c['member_count'] ?? 0}', 'Members'),
                      _stat(formatDate(c['created_at'] as String?), 'Created'),
                    ],
                  ),

                  const SizedBox(height: 28),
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
                          label: sending ? 'Sending...' : 'Request to Join',
                          onPressed: _requestToJoin,
                        ),
                ],
              ),
            ),

            // club picture in a white ring that overlaps the top edge
            Positioned(
              top: 0,
              child: Container(
                padding: const EdgeInsets.all(8),
                decoration: const BoxDecoration(
                  color: Colors.white,
                  shape: BoxShape.circle,
                ),
                child: CircleAvatar(
                  radius: 42,
                  backgroundColor: const Color(0xFFF7D7DE),
                  backgroundImage: (image != null && image.isNotEmpty)
                      ? NetworkImage(image)
                      : const AssetImage('assets/default_bookclub.png')
                          as ImageProvider,
                ),
              ),
            ),

            // close button
            Positioned(
              top: 66,
              right: 20,
              child: GestureDetector(
                onTap: () => Navigator.pop(context),
                child: Container(
                  width: 40,
                  height: 40,
                  decoration: const BoxDecoration(
                    color: Color(0xFFEDEFF2),
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(Icons.close,
                      size: 22, color: Color(0xFF8A8F98)),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}