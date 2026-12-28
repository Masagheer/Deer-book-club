import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:google_fonts/google_fonts.dart';

import 'package:deer_bookclub_app/widgets/headers/unread_dot.dart';
import 'package:deer_bookclub_app/widgets/popups/account_switch_sheet.dart';
import 'package:deer_bookclub_app/widgets/layout/screen_fit.dart';

/// Account page header: Go Back, "Account" with a dropdown arrow, settings.
class AccountHeader extends StatefulWidget {
  final VoidCallback onBack;
  final VoidCallback onSettings;

  const AccountHeader({
    super.key,
    required this.onBack,
    required this.onSettings,
  });

  @override
  State<AccountHeader> createState() => _AccountHeaderState();
}

class _AccountHeaderState extends State<AccountHeader> {
  bool _open = false;

  Future<void> _openSwitcher() async {
    setState(() => _open = true);
    await showAccountSwitcher(context);
    if (mounted) setState(() => _open = false);
  }

  @override
  Widget build(BuildContext context) {
    return Positioned(
      top: 0,
      left: 0,
      right: 0,
      child: ClipRRect(
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: 20, sigmaY: 20),
          child: Padding(
            padding: EdgeInsets.fromLTRB(22, headerTop(context), 22, 10),
            child: SizedBox(
              height: 48,
              child: Stack(
                alignment: Alignment.center,
                children: [
                  Align(
                    alignment: Alignment.centerLeft,
                    child: InkWell(
                      borderRadius: BorderRadius.circular(12),
                      onTap: widget.onBack,
                      child: Padding(
                        padding: const EdgeInsets.symmetric(vertical: 12),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const Icon(Icons.chevron_left_rounded, size: 26),
                            const SizedBox(width: 4),
                            Text('Go Back',
                                style: GoogleFonts.figtree(fontSize: 14)),
                          ],
                        ),
                      ),
                    ),
                  ),
                  InkWell(
                    borderRadius: BorderRadius.circular(12),
                    onTap: _openSwitcher,
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 10, vertical: 12),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          // same width as the arrow + dot on the right, so the
                          // word "Account" itself sits in the exact centre
                          const SizedBox(width: 35),
                          Text('Account',
                              style: GoogleFonts.figtree(
                                  fontSize: 17, fontWeight: FontWeight.bold)),
                          const SizedBox(width: 2),
                          AnimatedRotation(
                            turns: _open ? 0.5 : 0,
                            duration: const Duration(milliseconds: 260),
                            curve: Curves.easeOutCubic,
                            child: const Icon(
                                Icons.keyboard_arrow_down_rounded,
                                size: 22),
                          ),
                          const OtherAccountsDot(),
                        ],
                      ),
                    ),
                  ),
                  Align(
                    alignment: Alignment.centerRight,
                    child: IconButton(
                      onPressed: widget.onSettings,
                      icon: SvgPicture.asset('assets/svgs/gear.svg', width: 24),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
