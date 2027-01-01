import 'dart:math' as math;

import 'package:flutter/material.dart';

import 'package:deer_bookclub_app/widgets/avatars/user_avatar.dart';

import '../models/reader_settings.dart';
import 'places.dart';

/// A round picture with a thin edge, so that overlapping ones stay apart.
class PlaceFace extends StatelessWidget {
  final String? avatar;
  final double size;
  final Color edge;
  const PlaceFace({
    super.key,
    required this.avatar,
    required this.size,
    required this.edge,
  });

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(2),
    decoration: BoxDecoration(color: edge, shape: BoxShape.circle),
    child: UserAvatar(avatarUrl: avatar, size: size - 4),
  );
}

/// Friends' pictures above the page slider, each over their page.
class PlacesStrip extends StatelessWidget {
  static const double height = 40;
  static const double _face = 30;

  final ReaderPalette palette;
  final List<PlacedReader> friends; // only people who have started
  final int totalPages;
  final double inset; // from the edge to where the slider's line starts

  const PlacesStrip({
    super.key,
    required this.palette,
    required this.friends,
    required this.totalPages,
    required this.inset,
  });

  /// Where the middle of each picture goes. People close together are spread
  /// out a little, so that none disappears behind another.
  static List<double> spread(List<double> at, double width) {
    if (at.isEmpty) return at;
    final gap = math.min(14.0, width / at.length);
    final out = [...at];
    for (var i = 1; i < out.length; i++) {
      out[i] = math.max(out[i], out[i - 1] + gap);
    }
    out.last = math.min(out.last, width);
    for (var i = out.length - 2; i >= 0; i--) {
      out[i] = math.min(out[i], out[i + 1] - gap);
    }
    return out;
  }

  @override
  Widget build(BuildContext context) {
    final sorted = [...friends]..sort((a, b) => a.page!.compareTo(b.page!));
    return SizedBox(
      height: height,
      child: LayoutBuilder(
        builder: (context, box) {
          final width = box.maxWidth - inset * 2;
          final last = math.max(1, totalPages - 1);
          final at = [for (final f in sorted) width * f.page! / last];
          final faces = spread(at, width);
          return Stack(
            clipBehavior: Clip.none,
            children: [
              for (final x in at)
                Positioned(
                  left: inset + x - 1,
                  top: _face + 1,
                  child: Container(width: 2, height: 7, color: palette.muted),
                ),
              for (final (i, f) in sorted.indexed)
                Positioned(
                  left: inset + faces[i] - _face / 2,
                  top: 0,
                  child: PlaceFace(
                    avatar: f.who.avatar,
                    size: _face,
                    edge: palette.bar,
                  ),
                ),
            ],
          );
        },
      ),
    );
  }
}
