import 'dart:math' as math;
import 'package:deer_bookclub_app/widgets/theme/app_colors.dart';
import 'package:flutter/material.dart';
import 'package:deer_bookclub_app/widgets/avatars/user_avatar.dart';
import 'package:deer_bookclub_app/widgets/common/tap_target.dart';

/// Row of the six bundled avatars. The pink ring DRAWS itself around the
/// chosen one and the avatar scales up slightly.
/// [selectedId] null => none highlighted (e.g. a custom upload is active).
class DefaultAvatarPicker extends StatelessWidget {
  final String? selectedId;
  final ValueChanged<String> onSelected;

  /// Width available for the row. Passed in (instead of using LayoutBuilder)
  /// because this sits inside SliverFillRemaining, which measures its child
  /// with intrinsic sizes and LayoutBuilder can't provide those.
  final double availableWidth;

  const DefaultAvatarPicker({
    super.key,
    required this.selectedId,
    required this.onSelected,
    required this.availableWidth,
  });

  @override
  Widget build(BuildContext context) {
    const gap = 8.0;
    final n = AvatarRef.defaults.length;
    final tile = ((availableWidth - gap * (n - 1)) / n).clamp(40.0, 58.0);

    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        for (final id in AvatarRef.defaults)
          _AvatarTile(
            id: id,
            size: tile.toDouble(),
            selected: id == selectedId,
            onTap: () => onSelected(id),
          ),
      ],
    );
  }
}

class _AvatarTile extends StatelessWidget {
  final String id;
  final double size;
  final bool selected;
  final VoidCallback onTap;

  const _AvatarTile({
    required this.id,
    required this.size,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return TapTarget(
      minSize: 44,
      onTap: onTap,
      child: AnimatedScale(
        scale: selected ? 1.06 : 1.0,
        duration: const Duration(milliseconds: 220),
        curve: Curves.easeOutBack,
        child: TweenAnimationBuilder<double>(
          // begin: 0 makes the ring draw in on first build too
          tween: Tween<double>(begin: 0, end: selected ? 1 : 0),
          duration: const Duration(milliseconds: 380),
          curve: Curves.easeOutCubic,
          builder: (context, t, child) => CustomPaint(
            foregroundPainter: _RingPainter(t, context.colors.brand),
            child: child,
          ),
          child: Padding(
            padding: const EdgeInsets.all(5),
            child: UserAvatar(avatarUrl: id, size: size - 10),
          ),
        ),
      ),
    );
  }
}

class _RingPainter extends CustomPainter {
  final double progress;
  final Color color;
  _RingPainter(this.progress, this.color);

  @override
  void paint(Canvas canvas, Size size) {
    if (progress <= 0) return;
    const stroke = 2.5;
    final rect = Offset.zero & size;
    canvas.drawArc(
      rect.deflate(stroke / 2),
      -math.pi / 2,
      2 * math.pi * progress,
      false,
      Paint()
        ..color = color
        ..style = PaintingStyle.stroke
        ..strokeWidth = stroke
        ..strokeCap = StrokeCap.round,
    );
  }

  @override
  bool shouldRepaint(_RingPainter old) => 
      old.progress != progress || old.color != color;
}