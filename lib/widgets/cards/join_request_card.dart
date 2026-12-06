import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

class JoinRequestCard extends StatelessWidget {
  final String username;
  final String? avatarUrl;
  final String bookclubName;
  final String time;
  final bool busy;
  final VoidCallback onApprove;
  final VoidCallback onDeny;
  final VoidCallback? onProfileTap;
  final VoidCallback? onViewPending;

  const JoinRequestCard({
    super.key,
    required this.username,
    required this.avatarUrl,
    required this.bookclubName,
    required this.time,
    required this.busy,
    required this.onApprove,
    required this.onDeny,
    this.onProfileTap,
    this.onViewPending,
  });

  @override
  Widget build(BuildContext context) {
    final pink =
        GoogleFonts.figtree(fontSize: 14, color: const Color(0xFFE74265));
    final hasAvatar = avatarUrl != null && avatarUrl!.isNotEmpty;

    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: onViewPending,
      child: Padding(
      padding: const EdgeInsets.only(top: 5, bottom: 5, right: 30, left: 30),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          GestureDetector(
            onTap: onProfileTap,
            child: CircleAvatar(
              radius: 12,
              backgroundImage: hasAvatar
                  ? NetworkImage(avatarUrl!)
                  : const AssetImage('assets/pfp.png') as ImageProvider,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    GestureDetector(
                      onTap: onProfileTap,
                      child: Text(username,
                          style: GoogleFonts.breeSerif(fontSize: 14)),
                    ),
                    Text(time,
                        style: GoogleFonts.figtree(
                            fontSize: 12, color: const Color(0xFFA2A2A2))),
                  ],
                ),
                const SizedBox(height: 4),
                Text(
                  'A user by the name of “$username” wants to join your “$bookclubName” group.',
                  style: GoogleFonts.figtree(
                      fontSize: 12, color: const Color(0xFFA2A2A2)),
                ),
                const SizedBox(height: 12),
                Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  onViewPending != null
                      ? GestureDetector(
                          onTap: onViewPending,
                          child: Text('View pending requests', style: pink),
                        )
                      : const SizedBox(),
                  Row(
                    children: busy
                        ? const [
                            SizedBox(
                              width: 16,
                              height: 16,
                              child: CircularProgressIndicator(strokeWidth: 2),
                            ),
                          ]
                        : [
                            GestureDetector(
                              onTap: onApprove,
                              child: Text('Approve',
                                  style: pink.copyWith(fontWeight: FontWeight.bold)),
                            ),
                            const SizedBox(width: 20),
                            GestureDetector(
                              onTap: onDeny,
                              child: Text('Deny', style: pink),
                            ),
                          ],
                  ),
                ],
              ),
                // Row(
                //   mainAxisAlignment: MainAxisAlignment.end,
                //   children: busy
                //       ? const [
                //           SizedBox(
                //             width: 16,
                //             height: 16,
                //             child: CircularProgressIndicator(strokeWidth: 2),
                //           ),
                //         ]
                //       : [
                //           GestureDetector(
                //             onTap: onApprove,
                //             child: Text('Approve',
                //                 style: pink.copyWith(
                //                     fontWeight: FontWeight.bold)),
                //           ),
                //           const SizedBox(width: 20),
                //           GestureDetector(
                //             onTap: onDeny,
                //             child: Text('Deny', style: pink),
                //           ),
                //         ],
                // ),
              ],
            ),
          ),
        ],
      ),
    )
  );
  }
}