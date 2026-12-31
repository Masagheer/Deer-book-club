import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:google_fonts/google_fonts.dart';
import 'dart:io';
import 'package:deer_bookclub_app/screens/Notificcations/notifications.dart';
import 'package:deer_bookclub_app/screens/Account/account.dart';
import 'package:deer_bookclub_app/widgets/avatars/user_avatar.dart';
import 'package:deer_bookclub_app/services/account_switcher.dart';
import 'package:deer_bookclub_app/widgets/avatars/hold_to_switch.dart';
import 'package:deer_bookclub_app/widgets/headers/unread_dot.dart';
import 'package:deer_bookclub_app/widgets/popups/account_switch_sheet.dart';
import 'package:deer_bookclub_app/widgets/layout/screen_fit.dart';
import 'package:deer_bookclub_app/widgets/theme/app_colors.dart';

class MainHeaderTab extends StatelessWidget{
  final String pageName;
  final String? avatarUrl;
  final String? avatarFilePath;
  final VoidCallback? onAccountReturned;

  const MainHeaderTab({
    super.key,
    required this.pageName,
    this.avatarUrl,
    this.avatarFilePath,
    this.onAccountReturned,
  });

  @override
  Widget build(BuildContext context) {
    AccountSwitcher.instance.refreshUnread(); // throttled to once a minute
    return Positioned(
      top: 0,
      left: 0,
      right: 0,
      child: ClipRRect(
        child: BackdropFilter(
          filter: ImageFilter.blur(
            sigmaX: 20,
            sigmaY: 20,
          ),
          child: Container(
            child: Padding(
              padding: EdgeInsets.only(left: 30, right: 30, top: headerTop(context), bottom: 10,),
              child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    _PressScale(
                      onTap: () {
                        Navigator.push(context, 
                          MaterialPageRoute(builder: (context) => 
                            NotificationPage()));
                      },
                      child: Container(
                        width: 40,
                        decoration: BoxDecoration(
                          boxShadow: [
                            BoxShadow(
                              color: context.colors.brand.withOpacity(0.1),
                              blurRadius: 20,
                              spreadRadius: 0,
                              offset: const Offset(0, 4),
                            ),
                          ],
                        ),
                        child: SvgPicture.asset(
                          'assets/svgs/Bell.svg',
                          width: 24,
                        ),
                      ),
                    ),
                    
                    AnimatedSwitcher(
                      duration: const Duration(milliseconds: 250),
                      child: Text(
                        pageName,
                        key: ValueKey(pageName),
                        style: GoogleFonts.figtree(
                          color: context.colors.text,
                          fontSize: 17,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                  HoldToSwitch(
                    onTap: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (context) => const AccountDetailsPage(),
                        ),
                      ).then((_) => onAccountReturned?.call());
                    },
                    onHeld: () => showAccountSwitcher(context),
                    child: Stack(
                      clipBehavior: Clip.none,
                      children: [
                        Container(
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,

                        boxShadow: [
                          BoxShadow(
                            color: Colors.black.withOpacity(0.1),
                            blurRadius: 10.8,
                            spreadRadius: 0,
                            offset: const Offset(0, 4),
                          )
                        ]
                      ),
                      // cached uploaded picture first; otherwise the URL or
                      // bundled default ('pfp3') through UserAvatar
                      child: avatarFilePath != null &&
                              File(avatarFilePath!).existsSync()
                          ? ClipOval(
                              child: Image.file(
                                File(avatarFilePath!),
                                width: 43,
                                height: 43,
                                fit: BoxFit.cover,
                                errorBuilder: (_, __, ___) =>
                                    UserAvatar(avatarUrl: avatarUrl, size: 43),
                              ),
                            )
                          : UserAvatar(avatarUrl: avatarUrl, size: 43),
                        ),
                        const Positioned(
                          right: 0,
                          top: 0,
                          child: OtherAccountsDot(),
                        ),
                      ],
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
/// Shrinks slightly while pressed.
class _PressScale extends StatefulWidget {
  final Widget child;
  final VoidCallback onTap;
  const _PressScale({required this.child, required this.onTap});

  @override
  State<_PressScale> createState() => _PressScaleState();
}

class _PressScaleState extends State<_PressScale> {
  bool _down = false;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTapDown: (_) => setState(() => _down = true),
      onTapUp: (_) => setState(() => _down = false),
      onTapCancel: () => setState(() => _down = false),
      onTap: widget.onTap,
      child: AnimatedScale(
        scale: _down ? 0.85 : 1,
        duration: const Duration(milliseconds: 120),
        child: widget.child,
      ),
    );
  }
}
