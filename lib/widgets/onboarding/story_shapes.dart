import 'dart:math' as math;

import 'package:flutter/material.dart';

/// The shapes of the first slides. Everything is drawn in code, so there are
/// no picture files and it stays sharp on every screen.

/// Turns "M0,0 L10,10 C… Q… H… V… Z" into a path. Capital letters only.
Path shape(String d) {
  final path = Path();
  final parts = [
    for (final m in RegExp(r'[MLCQHVZ]|-?\d*\.?\d+').allMatches(d)) m[0]!
  ];
  final isLetter = RegExp('[A-Z]');
  var i = 0, x = 0.0, y = 0.0, command = '';
  double n() => double.parse(parts[i++]);
  while (i < parts.length) {
    if (isLetter.hasMatch(parts[i])) command = parts[i++];
    switch (command) {
      case 'M':
        path.moveTo(x = n(), y = n());
        command = 'L';
      case 'L':
        path.lineTo(x = n(), y = n());
      case 'H':
        path.lineTo(x = n(), y);
      case 'V':
        path.lineTo(x, y = n());
      case 'Q':
        final a = n(), b = n();
        path.quadraticBezierTo(a, b, x = n(), y = n());
      case 'C':
        final a = n(), b = n(), c = n(), e = n();
        path.cubicTo(a, b, c, e, x = n(), y = n());
      case 'Z':
        path.close();
    }
  }
  return path;
}

Path mirrored(Path p) =>
    p.transform(Matrix4.diagonal3Values(-1, 1, 1).storage);

/// The same "random" numbers every time, so the landscape never changes.
class Chance {
  Chance(int seed) : _random = math.Random(seed);
  final math.Random _random;
  double call([double from = 0, double to = 1]) =>
      from + (to - from) * _random.nextDouble();
}

/// Adds a ragged spruce to [to], standing on [x], [y].
void addPine(Path to, double x, double y, double height, Chance r) {
  final rows = math.max(6, (height / 11).round());
  final right = <Offset>[], left = <Offset>[];
  for (var i = 1; i <= rows; i++) {
    final t = i / rows;
    final top = -height + height * .95 * t;
    final width = height * .21 * math.pow(t, .85);
    // a branch goes out, then back to the trunk
    right
      ..add(Offset(width * r(.8, 1.12), top + r(0, 3) * height / 120))
      ..add(Offset(width * .38, top - height * .02));
    left
      ..add(Offset(-width * r(.8, 1.12), top + r(0, 3) * height / 120))
      ..add(Offset(-width * .42, top - height * .015));
  }
  final trunk = height * .018;
  to.addPolygon([
    for (final p in [
      Offset(0, -height),
      ...right,
      Offset(trunk, 0),
      Offset(trunk, 6),
      Offset(-trunk, 6),
      Offset(-trunk, 0),
      ...left.reversed,
    ])
      p.translate(x, y)
  ], true);
}

/// A line of mountains from [from] to [to], about [height] above [y].
Path ridge(double from, double to, double y, double height, double phase,
    double pace, Chance r) {
  final path = Path()..moveTo(from, 700);
  for (var x = from; x <= to + 6; x += 6) {
    final v = math.sin(x / 97 * pace + phase) * .5 +
        math.sin(x / 43 * pace + phase * 2.1) * .24 +
        math.sin(x / 17 + phase) * .06 +
        r(-.03, .03);
    path.lineTo(x, y - height * (.55 + v));
  }
  return path
    ..lineTo(to + 6, 700)
    ..close();
}

/// The book: upright and rounded, green cover, cream pages. Its bottom is at
/// 0,0 and it is 744 wide.
abstract final class BookShapes {
  static final cover = shape(
      'M-332,-519 L-44,-519 C-24,-519 -20,-511 0,-511 C20,-511 24,-519 44,-519 '
      'L332,-519 C356,-519 372,-503 372,-480 L372,-52 C372,-28 356,-12 332,-12 '
      'L62,-12 C44,-12 42,0 24,0 L-24,0 C-42,0 -44,-12 -62,-12 L-332,-12 '
      'C-356,-12 -372,-28 -372,-52 L-372,-480 C-372,-503 -356,-519 -332,-519Z');
  static final edges = shape(
      'M-347,-470 L347,-470 L347,-66 C347,-48 337,-38 320,-38 L58,-38 '
      'C40,-38 38,-27 24,-27 L-24,-27 C-38,-27 -40,-38 -58,-38 L-320,-38 '
      'C-337,-38 -347,-48 -347,-66Z');
  static final rightPage = shape(
      'M0,-486 C4,-510 26,-529 60,-529 L292,-529 C324,-529 347,-506 347,-476 '
      'L347,-69 L44,-69 C22,-69 6,-58 0,-41Z');
  static final leftPage = mirrored(rightPage);

  static double lineY(int i) => -446.0 + i * 40;
  static const marked = 2; // the highlighted line

  static Path _lines(bool right) {
    final path = Path();
    for (var i = 0; i < 9; i++) {
      final from = right ? 56.0 : -292.0;
      final to = right
          ? (i == 4 || i == 8 ? 190.0 : 292.0)
          : (i == 8 ? -150.0 : -56.0);
      path
        ..moveTo(from, lineY(i))
        ..lineTo(to, lineY(i));
    }
    return path;
  }

  static final rightLines = _lines(true);
  static final leftLines = _lines(false);
}

abstract final class BoatShapes {
  static final sailLight = shape('M-21,-20 L0,-60 L0,-14Z');
  static final sailDark = shape('M21,-20 L0,-60 L0,-14Z');
  static final hullLight = shape('M-48,-25 L0,-12 L0,2 L-31,2Z');
  static final hullDark = shape('M48,-25 L0,-12 L0,2 L31,2Z');
  static final print = shape('M-12,-27 L-3,-24 M-10,-33 L-3,-31 '
      'M-7,-39 L-3,-38 M-36,-15 L-8,-7 M-32,-9 L-8,-2');
  static final reflection =
      shape('M-46,-22 L46,-22 L30,2 L-30,2Z M-20,-22 L0,-58 L20,-22Z');
}

abstract final class CampShapes {
  static final outer = shape('M4,-62 C9,-44 28,-34 26,-13 C24,1 13,6 0,6 '
      'C-14,6 -25,-1 -25,-15 C-25,-28 -16,-33 -13,-44 C-8,-39 -7,-34 -6,-30 '
      'C1,-39 5,-50 4,-62Z');
  static final middle = shape('M2,-40 C5,-28 17,-22 16,-8 C15,2 8,5 0,5 '
      'C-9,5 -16,0 -15,-9 C-14,-18 -9,-21 -7,-28 C-4,-24 -3,-22 -3,-20 '
      'C0,-26 3,-32 2,-40Z');
  static final inner = shape('M0,-20 C3,-13 8,-10 8,-3 C7,3 4,5 0,5 '
      'C-5,5 -8,2 -8,-3 C-7,-9 -2,-13 0,-20Z');

  static final tent = [
    (shape('M-54,6 L-8,-78 L40,6Z'), const Color(0xFFC4314F)),
    (shape('M-8,-78 L40,6 L76,-8 L22,-80Z'), const Color(0xFF8E2446)),
    (shape('M-24,6 L-8,-58 L10,6Z'), const Color(0xFFFFCF7A)),
    (shape('M-24,6 L-8,-58 L-12,6Z'), const Color(0xFFF0A24E)),
  ];

  // friends, seen from behind
  static final body = shape('M-27,34 C-30,2 -20,-18 0,-18 C20,-18 30,2 27,34Z');
  static final neck = shape('M-6,-26 H6 V-14 Q0,-10 -6,-14Z');
  static final bun = shape('M-15,-34 C-17,-56 17,-56 15,-34 C14,-22 7,-19 0,-19 '
      'C-7,-19 -14,-22 -15,-34Z')
    ..addOval(Rect.fromCircle(center: const Offset(0, -57), radius: 7.5));
  static final long = shape('M-16,-36 C-17,-58 17,-58 16,-36 C17,-20 21,-8 17,4 '
      'C8,9 -8,9 -17,4 C-21,-8 -17,-20 -16,-36Z');
  static final short = shape('M-14.5,-36 C-17,-57 17,-57 14.5,-36 '
      'C13,-27 8,-25 0,-25 C-8,-25 -13,-27 -14.5,-36Z');
}

/// A thin moon around 0,0.
final Path crescent = Path.combine(
  PathOperation.difference,
  Path()..addOval(Rect.fromCircle(center: Offset.zero, radius: 28)),
  Path()..addOval(Rect.fromCircle(center: const Offset(12, -9), radius: 23)),
);

final Path island = shape('M-201,6 C-196,-30 -168,-52 -120,-58 '
    'C-60,-60 60,-60 120,-58 C168,-52 194,-28 201,6Z');
