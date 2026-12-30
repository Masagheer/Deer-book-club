import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:share_plus/share_plus.dart';
import 'package:deer_bookclub_app/models/club_draft.dart';
import 'package:deer_bookclub_app/services/bookclub_service.dart';
import 'package:deer_bookclub_app/services/social_links.dart';
import 'package:deer_bookclub_app/widgets/avatars/club_avatar.dart';
import 'package:deer_bookclub_app/widgets/buttons/animated_gradient_button.dart';
import 'package:deer_bookclub_app/widgets/buttons/secondary_button.dart';
import 'package:deer_bookclub_app/widgets/theme/brand_colors.dart';
import 'package:deer_bookclub_app/widgets/theme/app_colors.dart';

/// The club's invitation, drawn like a paper ticket, with copy and share.
class ShareLinkCard extends StatefulWidget {
  final String clubId;
  final String name;
  final String tagline;
  final String? imageUrl;
  final ClubAccess access;

  const ShareLinkCard({
    super.key,
    required this.clubId,
    required this.name,
    required this.tagline,
    required this.imageUrl,
    required this.access,
  });

  @override
  State<ShareLinkCard> createState() => _ShareLinkCardState();
}

class _ShareLinkCardState extends State<ShareLinkCard> {
  bool _copied = false;

  String get _text => bookclubShareText(widget.name, widget.clubId);

  Future<void> _copy() async {
    await Clipboard.setData(ClipboardData(text: bookclubLink(widget.clubId)));
    HapticFeedback.selectionClick();
    if (!mounted) return;
    setState(() => _copied = true);
    Future.delayed(const Duration(seconds: 2), () {
      if (mounted) setState(() => _copied = false);
    });
  }

  /// The phone's own share sheet: every app the user has.
  Future<void> _share() async {
    final box = context.findRenderObject() as RenderBox?;
    await Share.share(
      _text,
      // iPads need to know where the popover points
      sharePositionOrigin:
          box == null ? null : box.localToGlobal(Offset.zero) & box.size,
    );
  }

  Widget _ticketTop() => Container(
        width: double.infinity,
        padding: const EdgeInsets.fromLTRB(20, 26, 20, 26),
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [Color(0xFFE74265), Color(0xFFF08CA0)],
          ),
        ),
        child: Column(
          children: [
            Text('YOU\'RE INVITED TO',
                style: GoogleFonts.figtree(
                    fontSize: 11.5,
                    letterSpacing: 1.6,
                    fontWeight: FontWeight.w600,
                    color: Colors.white)),
            const SizedBox(height: 16),
            Container(
              padding: const EdgeInsets.all(4),
              decoration: const BoxDecoration(
                  color: Colors.white, shape: BoxShape.circle),
              child: ClubAvatar(imageUrl: widget.imageUrl, size: 92),
            ),
            const SizedBox(height: 14),
            Text(widget.name,
                textAlign: TextAlign.center,
                style: GoogleFonts.breeSerif(
                    fontSize: 25, height: 1.15, color: Colors.white)),
            if (widget.tagline.isNotEmpty) ...[
              const SizedBox(height: 6),
              Text(widget.tagline,
                  textAlign: TextAlign.center,
                  style: GoogleFonts.figtree(
                      fontSize: 14, height: 1.3, color: Colors.white)),
            ],
          ],
        ),
      );

  Widget _ticketBottom() => Container(
        color: context.colors.card,
        padding: const EdgeInsets.fromLTRB(18, 20, 10, 16),
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: _copy,
          child: Row(
            children: [
              Icon(Icons.link_rounded, color: context.colors.accent, size: 22),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  SocialLinks.displayUrl(bookclubLink(widget.clubId)),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: GoogleFonts.figtree(fontSize: 14),
                ),
              ),
              const SizedBox(width: 8),
              AnimatedContainer(
                duration: const Duration(milliseconds: 200),
                padding:
                    const EdgeInsets.symmetric(horizontal: 14, vertical: 9),
                decoration: BoxDecoration(
                  color: _copied ? context.colors.successTint : context.colors.pinkTint,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Text(
                  _copied ? 'Copied' : 'Copy',
                  style: GoogleFonts.figtree(
                      fontSize: 13.5,
                      fontWeight: FontWeight.w600,
                      color: _copied ? context.colors.success : context.colors.accent),
                ),
              ),
            ],
          ),
        ),
      );

  @override
  Widget build(BuildContext context) {
    final a = widget.access;
    return Column(
      children: [
        PhysicalShape(
          clipper: const _TicketClipper(),
          color: context.colors.card,
          elevation: 8,
          shadowColor: kBrandPink.withValues(alpha: 0.35),
          clipBehavior: Clip.antiAlias,
          child: Column(
            children: [
              _ticketTop(),
              // the perforated line sits between the two notches
              Container(
                color: context.colors.card,
                height: _TicketClipper.tear,
                padding: const EdgeInsets.symmetric(horizontal: 18),
                child: CustomPaint(
                    size: Size.infinite, painter: _DashPainter(context.colors.pinkTintBorder)),
              ),
              _ticketBottom(),
            ],
          ),
        ),
        const SizedBox(height: 22),
        Row(
          children: [
            Icon(
                a.approvalRequired
                    ? Icons.how_to_reg_outlined
                    : Icons.meeting_room_outlined,
                size: 18,
                color: context.colors.accent),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                a.approvalRequired
                    ? 'People who open this link ask to join, and you approve them.'
                    : 'People who open this link can join right away.',
                style: GoogleFonts.figtree(
                    fontSize: 13.5, height: 1.35, color: context.colors.textSoft),
              ),
            ),
          ],
        ),
        const SizedBox(height: 18),
        AnimatedGradientButton(label: 'Share invitation', onPressed: _share),
        const SizedBox(height: 10),
        SecondaryButton(
          label: 'Send on WhatsApp',
          onPressed: () => SocialLinks.open(
              'https://wa.me/?text=${Uri.encodeComponent(_text)}'),
        ),
      ],
    );
  }
}

/// Rounded card with a half circle cut out of each side at the tear line.
class _TicketClipper extends CustomClipper<Path> {
  const _TicketClipper();
  static const tear = 12.0;
  static const _bottom = 74.0; // height of the link part
  static const _r = 11.0;

  @override
  Path getClip(Size size) {
    final y = size.height - _bottom - tear / 2;
    final card = Path()
      ..addRRect(RRect.fromRectAndRadius(
          Offset.zero & size, const Radius.circular(24)));
    final holes = Path()
      ..addOval(Rect.fromCircle(center: Offset(0, y), radius: _r))
      ..addOval(Rect.fromCircle(center: Offset(size.width, y), radius: _r));
    return Path.combine(PathOperation.difference, card, holes);
  }

  @override
  bool shouldReclip(covariant CustomClipper<Path> oldClipper) => false;
}

class _DashPainter extends CustomPainter {
  final Color color;
  const _DashPainter(this.color);

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..strokeWidth = 2
      ..strokeCap = StrokeCap.round;
    final y = size.height / 2;
    for (var x = 0.0; x < size.width; x += 11) {
      canvas.drawLine(Offset(x, y), Offset(x + 5, y), paint);
    }
  }

  @override
  bool shouldRepaint(_DashPainter old) => old.color != color;
}
