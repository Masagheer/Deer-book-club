import 'package:flutter/material.dart';
import 'package:deer_bookclub_app/widgets/theme/app_colors.dart';

import 'package:deer_bookclub_app/models/year_end.dart';
import 'package:deer_bookclub_app/widgets/avatars/user_avatar.dart';

/// Overlapping profile pictures. Each one bounces in when it arrives.
class AvatarPile extends StatelessWidget {
  final List<YearEndMember> members;
  final double size;
  final int max;
  final Color? ring; // the page behind it when null

  const AvatarPile(
    this.members, {
    super.key,
    this.size = 24,
    this.max = 3,
    this.ring,
  });

  @override
  Widget build(BuildContext context) {
    final shown = members.take(max).toList();
    if (shown.isEmpty) return const SizedBox.shrink();
    final step = size * 0.72;
    return SizedBox(
      width: size + step * (shown.length - 1),
      height: size,
      child: Stack(
        children: [
          for (final (i, m) in shown.indexed)
            AnimatedPositioned(
              key: ValueKey(m.id),
              duration: const Duration(milliseconds: 300),
              curve: Curves.easeOut,
              left: i * step,
              child: PopIn(
                child: RingedAvatar(m, size: size, ring: ring),
              ),
            ),
        ],
      ),
    );
  }
}

class RingedAvatar extends StatelessWidget {
  final YearEndMember member;
  final double size;
  final Color? ring; // the page behind it when null
  const RingedAvatar(
    this.member, {
    super.key,
    required this.size,
    this.ring,
  });

  @override
  Widget build(BuildContext context) {
    final border = size * 0.06;
    return Container(
      width: size,
      height: size,
      padding: EdgeInsets.all(border),
      decoration: BoxDecoration(color: ring ?? context.colors.page, shape: BoxShape.circle),
      child: UserAvatar(avatarUrl: member.avatar, size: size - border * 2),
    );
  }
}

/// Grows from nothing with a little overshoot, once.
class PopIn extends StatelessWidget {
  final Widget child;
  final int delayMs;
  const PopIn({super.key, required this.child, this.delayMs = 0});

  @override
  Widget build(BuildContext context) {
    const dur = 450;
    final total = dur + delayMs;
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: 1),
      duration: Duration(milliseconds: total),
      builder: (_, t, child) => Transform.scale(
        scale: Curves.easeOutBack.transform(
          ((t * total - delayMs) / dur).clamp(0.0, 1.0),
        ),
        child: child,
      ),
      child: child,
    );
  }
}
