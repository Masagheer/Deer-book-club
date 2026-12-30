import 'dart:io';
import 'package:flutter/material.dart';
import 'package:deer_bookclub_app/widgets/avatars/user_avatar.dart';
import 'package:deer_bookclub_app/widgets/theme/app_colors.dart';

/// Large avatar with a pencil badge. Cross-fades when the picture changes.
/// [tapLayer] sits on top of the circle and receives the taps (the page puts
/// the existing CustomImagePicker there so we reuse its pick + crop flow).
class AvatarPreview extends StatelessWidget {
  final double size;
  final String? avatarUrl; // 'pfpN' or an https URL
  final File? file;
  final int version; // bump to force a fresh cross-fade for a new image
  final Widget? tapLayer;

  const AvatarPreview({
    super.key,
    required this.size,
    this.avatarUrl,
    this.file,
    this.version = 0,
    this.tapLayer,
  });

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: size + 12,
      height: size + 12,
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          Center(
            child: AnimatedSwitcher(
              duration: const Duration(milliseconds: 320),
              switchInCurve: Curves.easeOutCubic,
              transitionBuilder: (child, anim) => FadeTransition(
                opacity: anim,
                child: ScaleTransition(
                  scale: Tween<double>(begin: 0.92, end: 1).animate(anim),
                  child: child,
                ),
              ),
              child: UserAvatar(
                key: ValueKey('${file?.path ?? avatarUrl}#$version'),
                size: size,
                avatarUrl: avatarUrl,
                file: file,
              ),
            ),
          ),
          Positioned(
            right: 4,
            bottom: 4,
            child: Container(
              width: 38,
              height: 38,
              decoration: BoxDecoration(
                color: context.colors.card,
                shape: BoxShape.circle,
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.10),
                    blurRadius: 8,
                    offset: const Offset(0, 2),
                  ),
                ],
              ),
              child: Icon(Icons.edit_outlined,
                  size: 19, color: context.colors.accent),
            ),
          ),
          if (tapLayer != null)
            Positioned.fill(
              child: Center(
                child: SizedBox(width: size, height: size, child: tapLayer),
              ),
            ),
        ],
      ),
    );
  }
}