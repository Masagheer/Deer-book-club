import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:deer_bookclub_app/widgets/onboarding/story_shapes.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

double _clamp(double x) => x.clamp(0.0, 1.0);

/// Starts and ends softly.
double _soft(double x) => x * x * (3 - 2 * x);

/// Goes a little too far, then settles.
double _spring(double x) {
  final v = _clamp(x) - 1;
  return 1 + 2.2 * v * v * v + 1.2 * v * v;
}

/// Morning, sunset, night. Each colour blends from one to the next.
enum StoryColor {
  sky0(0xFF8FCBD3, 0xFF4A4A86, 0xFF0B1733, dim: 0xFF16304A),
  sky1(0xFFCFE3CF, 0xFFC4668A, 0xFF17305A, dim: 0xFF2F5366),
  sky2(0xFFFDE3B0, 0xFFFF9F7A, 0xFF2C5680, dim: 0xFF8A7A78),
  sky3(0xFFFFCF92, 0xFFFFD08F, 0xFF5488A3, dim: 0xFFC08E74),
  far(0xFFA9C9BD, 0xFFB0668C, 0xFF2A4F78, dim: 0xFF4D6D78),
  middle(0xFF6FA7A0, 0xFF84447A, 0xFF1E3F68, dim: 0xFF345663),
  near(0xFF3F8587, 0xFF5C2F68, 0xFF163157, dim: 0xFF234450),
  haze(0xFFFBDCAE, 0xFFFFAB84, 0xFF3F6F93, dim: 0xFFA9826F),
  trees(0xFF2C6E74, 0xFF47275C, 0xFF10264A, dim: 0xFF1A3944),
  water0(0xFFF6D9A8, 0xFFFF9D80, 0xFF2F5F86, dim: 0xFFA8806F),
  water1(0xFF4F9FA0, 0xFF7A3D73, 0xFF142F55, dim: 0xFF234C5A),
  ground0(0xFF1D5A5E, 0xFF3A1F4E, 0xFF0C1D3A, dim: 0xFF123038),
  ground1(0xFF0C3338, 0xFF1D1030, 0xFF050D1F, dim: 0xFF07171C),
  closeTrees(0xFF124449, 0xFF29143C, 0xFF071429, dim: 0xFF0B222A),
  page0(0xFFFDF4E4, 0xFFFFE6D0, 0xFFB9C6D8, dim: 0xFFE6DCC8),
  page1(0xFFF3E9D7, 0xFFF8D3C0, 0xFF9FB0C8, dim: 0xFFD2C6B0),
  pageEdge(0xFFEAD5B1, 0xFFE0A38F, 0xFF7088A8, dim: 0xFFA8977A),
  cover(0xFF0A655C, 0xFF22535C, 0xFF12384A, dim: 0xFF0B4A47),
  print(0xFFC9B698, 0xFFCF9488, 0xFF7088A8, dim: 0xFFA39581),
  title(0xFF123A40, 0xFFFFFFFF, 0xFFFFFFFF, dim: 0xFFFFFFFF),
  words(0xFF2C5358, 0xFFFFE9DE, 0xFFCFDEEC, dim: 0xFFD8E4E6);

  const StoryColor(this._morning, this._sunset, this._night,
      {required int dim})
      : _dim = dim;
  final int _morning, _sunset, _night;
  final int _dim; // the morning in dark mode

  /// The colour at [page]: 0 is the first slide, 2 the last.
  Color at(double page, {required bool dark}) => page < 1
      ? Color.lerp(Color(dark ? _dim : _morning), Color(_sunset), page)!
      : Color.lerp(Color(_sunset), Color(_night), page - 1)!;
}

/// Where the story is right now. The page moves it, the painter draws it.
class StoryScene extends ChangeNotifier {
  StoryScene({this.still = false});

  /// The phone asks for less motion: nothing moves by itself.
  bool still;

  /// 0 is the first slide, 2 the last. Anything between is on the way.
  final page = ValueNotifier<double>(0);

  /// Seconds since the start.
  double time = 0;

  /// How far each slide's own entrance is, 0 to 1.
  final entered = [0.0, 0.0, 0.0];

  double _pagesTurnFrom = 0;

  void tick(double seconds) {
    time += seconds;
    for (var i = 0; i < 3; i++) {
      final here = (page.value - i).abs() < .4;
      entered[i] = still
          ? (here ? 1 : 0)
          : _clamp(entered[i] +
              (here ? seconds / (i == 1 ? 2.3 : 1.7) : -seconds * 1.5));
    }
    if (entered[0] < .05) _pagesTurnFrom = time;
    notifyListeners();
  }

  /// How far the line under the slide's word is drawn.
  double underline(int slide) => _soft(_clamp(entered[slide] * 2.2 - .4));

  /// The clock for things that move by themselves.
  double get t => still ? 0 : time;

  /// How far a book's page has turned: now and then on the first slide, once
  /// on the second, before the highlight.
  double pageTurn(int slide) => still
      ? 0
      : _soft(_clamp(slide == 0
          ? ((time - _pagesTurnFrom - 1.4) % 5.2) / 1.3
          : entered[1] * 2.6 / 1.1));

  @override
  void dispose() {
    page.dispose();
    super.dispose();
  }
}

/// Draws the landscape. It is designed on a 402 by 874 screen. [scale] fits it
/// to this one from the bottom up; wider and taller screens see more of it.
class StoryPainter extends CustomPainter {
  StoryPainter({
    required this.scene,
    required this.land,
    required this.scale,
    required this.dark,
    required this.brand,
    this.grain,
  }) : super(repaint: scene);

  final StoryScene scene;
  final StoryLand land;
  final double scale;
  final bool dark;
  final Color brand;
  final ui.Image? grain;

  static const _paper = Color(0xFFFFFAF2);
  static const _ink = Color(0xFF2B2430);
  static const _violet = Color(0xFF7A5BB0);
  static const _teal = Color(0xFF3F8587);
  static const _gold = Color(0xFFFFD27A);
  static const _glow = Color(0xFFFFD98A);
  static const _shore = 560.0;

  late Canvas _c;
  late double _p, _t;

  Color _col(StoryColor c, [double opacity = 1]) {
    final v = c.at(_p, dark: dark);
    return opacity == 1 ? v : v.withValues(alpha: opacity);
  }

  // ---- small helpers

  void _fill(Path path, Color color) => _c.drawPath(path, Paint()..color = color);

  void _line(Path path, Color color, double width) => _c.drawPath(
      path,
      Paint()
        ..color = color
        ..style = PaintingStyle.stroke
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round
        ..strokeWidth = width);

  Paint _shade(double top, double bottom, List<Color> colors,
          [List<double>? stops]) =>
      Paint()
        ..shader = ui.Gradient.linear(
            Offset(0, top), Offset(0, bottom), colors, stops);

  void _light(Offset at, double rx, double ry, Color color, double opacity) {
    if (opacity <= 0) return;
    _at(at.dx, at.dy, sx: rx, sy: ry, () {
      _c.drawCircle(
          Offset.zero,
          1,
          Paint()
            ..shader = ui.Gradient.radial(Offset.zero, 1, [
              color.withValues(alpha: opacity.clamp(0, 1)),
              color.withValues(alpha: 0),
            ]));
    });
  }

  void _at(double x, double y, VoidCallback draw,
      {double sx = 1, double? sy, double turn = 0}) {
    _c.save();
    _c.translate(x, y);
    if (turn != 0) _c.rotate(turn * math.pi / 180);
    if (sx != 1 || sy != null) _c.scale(sx, sy ?? sx);
    draw();
    _c.restore();
  }

  void _faded(double opacity, Rect bounds, VoidCallback draw) {
    if (opacity <= 0) return;
    if (opacity >= 1) return draw();
    _c.saveLayer(
        bounds, Paint()..color = Colors.black.withValues(alpha: opacity));
    draw();
    _c.restore();
  }

  void _text(String s, double x, double y, double size, Color color,
      {FontWeight weight = FontWeight.w600, bool centered = true}) {
    final p = land.text(s, size, weight, color);
    // y is the line the letters stand on
    p.paint(
        _c,
        Offset(centered ? x - p.width / 2 : x,
            y - p.computeDistanceToActualBaseline(TextBaseline.alphabetic)));
  }

  /// Where slide [i]'s own things start, sideways. [speed] is how fast they
  /// pass: far things slowly, close things fast.
  double _slideX(int i, [double speed = 1]) => (i - _p) * land.width * speed;
  bool _seen(int i) => (i - _p).abs() < 1;

  // ---- the picture

  @override
  void paint(Canvas canvas, Size size) {
    _c = canvas;
    _p = scene.page.value;
    _t = scene.t;
    canvas.save();
    canvas.clipRect(Offset.zero & size);
    canvas.translate(size.width / 2, size.height);
    canvas.scale(scale);
    canvas.translate(-201, -874);
    final all = Rect.fromLTRB(land.left, 874 - size.height / scale,
        land.right, 874);

    _sky(all);
    _mountains();
    if (_p > 1) _months();
    _water();
    if (_seen(0)) _at(_slideX(0), 0, _lake);
    _c.drawPath(
        land.shore.shift(Offset(-_p * land.width, 0)),
        _shade(705, 772,
            [_col(StoryColor.ground0), _col(StoryColor.ground1)]));
    _fill(land.grass.shift(Offset(-_p * land.width, 0)),
        _col(StoryColor.ground0));
    if (_seen(1)) _at(_slideX(1), 0, _comments);
    if (_seen(2)) _at(_slideX(2), 0, _camp);
    for (var i = 0; i < 3; i++) {
      if ((i - _p).abs() < 1.1) {
        _fill(land.closeTrees[i].shift(Offset(_slideX(i, 1.24), 0)),
            _col(StoryColor.closeTrees));
      }
    }
    _c.drawRect(Rect.fromLTRB(all.left, 770, all.right, 875),
        Paint()..color = _col(StoryColor.ground1));
    canvas.restore();

    if (grain != null) {
      canvas.drawRect(
          Offset.zero & size,
          Paint()
            ..shader = ui.ImageShader(grain!, TileMode.repeated,
                TileMode.repeated, Matrix4.identity().storage));
    }
  }

  void _sky(Rect all) {
    _c.drawRect(
        all,
        _shade(all.top, _shore, [
          _col(StoryColor.sky0),
          _col(StoryColor.sky1),
          _col(StoryColor.sky2),
          _col(StoryColor.sky3),
        ], const [0, .47, .78, 1]));

    final night = _clamp((_p - .8) * .9 + (dark ? .45 : 0));
    if (night > 0) {
      final paint = Paint();
      for (final s in land.stars) {
        final twinkle =
            s.twinkles ? .45 + .4 * math.sin(_t * 1.6 + s.phase) : .75;
        // softer behind the words, so they stay easy to read
        final soft = s.at.dy > .13 && s.at.dy < .45 ? .3 : 1;
        paint.color = Colors.white.withValues(alpha: night * twinkle * soft);
        _c.drawCircle(
            Offset(s.at.dx, all.top + s.at.dy * (_shore - all.top)), s.size,
            paint);
      }
    }

    final sun = _clamp(1.7 - _p);
    if (sun > 0) {
      final at = Offset(300 - _p * 84, 334 + math.pow(_p, 1.5) * 156);
      _light(at, 110, 110, _glow, .72 * sun);
      _c.drawCircle(at, 50,
          Paint()..color = const Color(0xFFFFF0C4).withValues(alpha: sun));
    }
    final moon = _clamp((_p - 1.1) * 2);
    if (moon > 0) {
      final at = Offset(70 + (2 - _p) * 40, 322 + (2 - _p) * 260);
      _light(at, 70, 70, _glow, .32 * moon);
      _fill(crescent.shift(at),
          const Color(0xFFFFF6DD).withValues(alpha: moon));
    }

    _at(-_p * land.width * .12 + math.sin(_t * .12) * 14, 0, () {
      _fill(land.clouds, Colors.white.withValues(alpha: .5 - .16 * _p));
    });
  }

  void _mountains() {
    void row(Path path, double speed, Color top, Color bottom, double end) {
      final b = path.getBounds();
      _at(-_p * land.width * speed, 0, () {
        _c.drawPath(
            path,
            _shade(b.top, b.top + b.height * end, [top, bottom]));
      });
    }

    final haze = _col(StoryColor.haze), middle = _col(StoryColor.middle);
    row(land.far, .18, _col(StoryColor.far), haze, .55);
    row(land.middle, .34, middle, haze, .75);
    row(land.near, .5, _col(StoryColor.near), middle, 1);
    _fill(land.shoreTrees.shift(Offset(-_p * land.width * .6, 0)),
        _col(StoryColor.trees, .9));
  }

  /// The year: twelve months that grow into mountains.
  void _months() {
    final x = _slideX(2, .75);
    for (var i = 0; i < 12; i++) {
      final grown = _spring(scene.entered[2] * 2.2 - i * .09);
      if (grown <= 0) continue;
      final m = land.months[i];
      final best = i == 11;
      const pink = [Color(0xFFFFD9C2), Color(0xFFF4869A), Color(0xFF7A3F78)];
      const dim = [Color(0xFFF3A7A2), Color(0xFFB9557F), Color(0xFF4D2F66)];
      const gold = [Color(0xFFFFF3CF), Color(0xFFFFC65C), Color(0xFFA4607C)];
      _at(x + 34 + i * 30.4, _shore + 2, sy: grown, () {
        _c.drawPath(m.left,
            _shade(-m.height, 0, best ? gold : pink, const [0, .35, 1]));
        _c.drawPath(m.right,
            _shade(-m.height, 0, best ? pink : dim, const [0, .35, 1]));
        _fill(m.snow, const Color(0xEBFFF4E2));
      });
    }
  }

  void _water() {
    _c.drawRect(
        Rect.fromLTRB(land.left, _shore, land.right, 874),
        _shade(_shore, 874, [
          _col(StoryColor.water0),
          _col(StoryColor.water1),
          _col(StoryColor.ground0),
        ], const [0, .45, 1]));
    final paint = Paint();
    for (final g in land.glints) {
      paint.color = Colors.white.withValues(
          alpha: .1 + .22 * (1 + math.sin(_t * 1.3 + g.phase)));
      _c.drawRRect(
          g.shape.shift(Offset(math.sin(_t * .6 + g.phase) * 7, 0)), paint);
    }
    final letters = _clamp(scene.entered[2] * 2);
    if (_p > 1 && letters > 0) {
      for (var i = 0; i < 12; i++) {
        _text('JFMAMJJASOND'[i], _slideX(2, .75) + 34 + i * 30.4, 579, 12,
            const Color(0xFFFFE3DA).withValues(alpha: letters),
            weight: FontWeight.w700);
      }
    }
  }

  // ---- first slide

  void _lake() {
    _at(201, 566, () {
      _c.drawPath(
          island,
          _shade(-60, 6, [_col(StoryColor.near), _col(StoryColor.trees)]));
      _fill(land.islandTrees, _col(StoryColor.trees));
      _at(0, -36, sx: .345, () => _book(scene.pageTurn(0)));
    });
    final a = scene.entered[0];
    _boat(0, a, 206, 640, .52, 'You · Ch. 4', brand, you: true);
    _boat(1, a, 322, 684, .74, 'Noor · Ch. 9', _teal);
    _boat(2, a, 122, 728, .96, 'Sara · Ch. 12', _violet);
  }

  void _boat(int i, double entered, double x, double y, double size,
      String label, Color color,
      {bool you = false}) {
    final k = _spring(entered * 1.7 - i * .25);
    final away = Offset(i == 2 ? 90 : -70, -(18.0 + i * 8)) * (1 - k);
    _at(
      x + away.dx + math.sin(_t * .45 + i * 2) * 7,
      y + away.dy + math.sin(_t * 1.5 + i * 1.7) * 2.4,
      turn: math.sin(_t * 1.2 + i * 2) * 2.6,
      () => _faded(_clamp(entered * 3 - i * .3),
          const Rect.fromLTRB(-90, -110, 90, 50), () {
        _at(0, 0, sx: size, () {
          _at(0, 0, sy: -.55,
              () => _fill(BoatShapes.reflection, const Color(0x47FFFAF0)));
          _fill(BoatShapes.sailLight, const Color(0xFFFFFDF6));
          _fill(BoatShapes.sailDark, const Color(0xFFE4CFAE));
          _fill(BoatShapes.hullLight, const Color(0xFFFFF6E4));
          _fill(BoatShapes.hullDark, const Color(0xFFECD9B8));
          _line(BoatShapes.print, const Color(0xFFC7A988), 1.6);
        });
        _at(0, -60 * size - 24, () => _nameTag(label, color, you));
      }),
    );
  }

  void _nameTag(String label, Color color, bool you) {
    final back = you ? _gold : _paper;
    final text = land.text(label, 13, FontWeight.w600, _ink);
    final w = text.width + 45, left = -w / 2;
    _fill(shape('M-6,13 L0,21 L6,13Z'), back);
    _pill(Rect.fromLTWH(left, -16, w, 31), back);
    _c.drawCircle(Offset(left + 15.5, -.5), 10.5, Paint()..color = color);
    _text(label[0], left + 15.5, 4, 12, Colors.white, weight: FontWeight.w700);
    _text(label, left + 32, 4.4, 13, _ink, centered: false);
  }

  void _pill(Rect r, Color color) => _c.drawRRect(
      RRect.fromRectAndRadius(r, Radius.circular(r.height / 2)),
      Paint()..color = color);

  // ---- the book

  void _book(double turned, {double highlight = -1}) {
    final light = _col(StoryColor.page0), shade = _col(StoryColor.page1);
    final print = _col(StoryColor.print, .75);
    void page(bool right) {
      _fill(right ? BookShapes.rightPage : BookShapes.leftPage,
          right ? shade : light);
      _line(right ? BookShapes.rightLines : BookShapes.leftLines, print, 9);
    }

    _fill(BookShapes.cover, _col(StoryColor.cover));
    _fill(BookShapes.edges, _col(StoryColor.pageEdge));
    page(false);
    page(true);

    if (highlight > 0) {
      final y = BookShapes.lineY(BookShapes.marked);
      final line = Path()
        ..moveTo(56, y)
        ..lineTo(56 + 236 * highlight, y);
      _line(line, const Color(0xFFFFC940), 30);
      _line(line, const Color(0xFF7A4A3E), 9);
    }

    if (turned <= 0 || turned >= 1) return;
    // The turning page is the same page, squeezed towards the fold and slanted.
    final angle = turned * math.pi;
    final open = math.cos(angle), lift = math.sin(angle), right = open >= 0;
    final under = right ? BookShapes.rightPage : BookShapes.leftPage;
    _fill(under, const Color(0xFF3A2430).withValues(alpha: lift * .1));
    _c.save();
    final m = Matrix4.identity()
      ..setEntry(0, 0, math.max(.004, open.abs()))
      ..setEntry(1, 0, (right ? -.2 : .2) * lift);
    _c.transform(m.storage);
    page(right);
    _fill(under, const Color(0xFFFFFAF0).withValues(alpha: lift * .75));
    _c.restore();
  }

  // ---- second slide

  void _comments() {
    final b = scene.entered[1] * 2.6;
    _light(const Offset(201, 642), 215, 165, _glow, .5);
    _at(201, 752, sx: .395, () {
      _book(scene.pageTurn(1), highlight: _soft(_clamp((b - 1) * 1.4)));
    });

    final spark = Paint();
    for (var i = 0; i < 16; i++) {
      final up = (_t * .09 + i * .0625) % 1;
      spark.color = const Color(0xFFFFE7A8).withValues(
          alpha: scene.entered[1] * math.sin(up * math.pi) * .9);
      _c.drawCircle(
          Offset(201 + math.sin(i * 2.4 + _t * .5) * (30 + up * 130),
              690 - up * 400),
          1.4 + (i * 7 % 5) * .4,
          spark);
    }
    _bubble(0, b, 134, 326, 'Wait, WHAT?!', 'S', _violet, -1);
    _bubble(1, b, 262, 402, 'The sister did it', 'N', _teal, 1);
    _bubble(2, b, 154, 482, 'I’m crying at this line', 'Y', brand, -1);
  }

  void _bubble(int j, double b, double x, double y, String words,
      String initial, Color color, int tail) {
    final late = b - 1.1 - (2 - j) * .25; // the lowest one comes first
    final k = _spring(late);
    final text = land.text(words, 15, FontWeight.w600, _ink);
    final w = text.width + 66, left = -w / 2;
    _at(
      x + (1 - k) * (j == 1 ? -60 : 40) + math.sin(_t * .7 + j * 2) * 4,
      y + (1 - k) * const [320, 240, 150][j] + math.sin(_t * 1.1 + j * 1.9) * 5,
      sx: .25 + .75 * k,
      turn: math.sin(_t * .8 + j) * 1.6,
      () => _faded(_clamp(late * 4),
          Rect.fromLTRB(left * 1.3, -50, -left * 1.3, 50), () {
        _light(Offset.zero, w * .62, 48, _glow, .65);
        final tip = tail * w * .22;
        _fill(
            Path()
              ..moveTo(tip - 9, 18)
              ..lineTo(tail * w * .3, 37)
              ..lineTo(tip + 11, 18)
              ..close(),
            _paper);
        _pill(Rect.fromLTWH(left, -23, w, 46), _paper);
        _c.drawCircle(Offset(left + 23, 0), 16, Paint()..color = color);
        _text(initial, left + 23, 5, 15, Colors.white,
            weight: FontWeight.w700);
        _text(words, left + 47, 5.2, 15, _ink, centered: false);
      }),
    );
  }

  // ---- third slide

  void _camp() {
    final c = scene.entered[2];
    _light(const Offset(201, 676), 170, 96, const Color(0xFFFF8E42),
        .56 + math.sin(_t * 8) * .09);
    _at(73, 712, () {
      for (final (path, color) in CampShapes.tent) {
        _fill(path, color);
      }
    });
    _line(shape('M179,700 L223,692'), const Color(0xFF6B3B35), 9);
    _line(shape('M179,692 L223,700'), const Color(0xFF8A5140), 9);

    final size = 1.05 * (.7 + .3 * _spring(c * 2 - .5));
    final flicker = 1 + math.sin(_t * 9) * .05 + math.sin(_t * 14.3) * .04;
    _c.save();
    _c.translate(201, 692);
    _c.scale(size / flicker, size * flicker);
    _c.skew(math.tan(math.sin(_t * 5) * 3 * math.pi / 180), 0);
    _fill(CampShapes.outer, const Color(0xFFFF6A3A));
    _fill(CampShapes.middle, const Color(0xFFFFB23E));
    _fill(CampShapes.inner, const Color(0xFFFFF0BD));
    _c.restore();

    void friend(double x, double y, double s, int shirt, Path hair, int color) {
      _at(x, y, sx: s, () {
        _fill(CampShapes.body, Color(shirt));
        _fill(CampShapes.neck, const Color(0xFFB9745A));
        _c.drawOval(
            Rect.fromCenter(
                center: const Offset(0, -36), width: 26, height: 30),
            Paint()..color = const Color(0xFFC98468));
        _fill(hair, Color(color));
      });
    }

    friend(263, 706, .86, 0xFFD98A4A, CampShapes.long, 0xFF3A2130);
    friend(313, 708, .86, 0xFF4F8F97, CampShapes.short, 0xFF20182A);
    friend(359, 706, .82, 0xFFB65A86, CampShapes.bun, 0xFF5D3324);
    _pill(const Rect.fromLTWH(235, 727, 154, 15), const Color(0xFF5B3336));
    _pill(const Rect.fromLTWH(235, 727, 154, 5), const Color(0xFF8A5140));

    void book(double x, double y, double w, Color color) => _c.drawRRect(
        RRect.fromRectAndRadius(
            Rect.fromLTWH(x, y, w, 7), const Radius.circular(1.5)),
        Paint()..color = color);
    book(132, 720, 34, const Color(0xFF4F8F97));
    book(135, 713, 31, const Color(0xFFFFC65C));
    book(133, 706, 29, brand);

    void note(String words, double x, double y, double wait) {
      final k = _clamp(c * 2.4 - wait);
      final text = land.text(words, 13, FontWeight.w600, _ink);
      final r = Rect.fromCenter(
          center: Offset(x, y + (1 - _soft(k)) * 14),
          width: text.width + 26,
          height: 29);
      _faded(k, r.inflate(2), () {
        _pill(r, _paper);
        _text(words, r.center.dx, r.center.dy + 4.6, 13, _ink);
      });
    }

    note('42 books read', 305, 346, 1.35);
    note('12-day streak', 201, 612, .9);
  }

  @override
  bool shouldRepaint(StoryPainter old) =>
      old.land != land ||
      old.scale != scale ||
      old.dark != dark ||
      old.brand != brand ||
      old.grain != grain;
}

class StoryStar {
  StoryStar(this.at, this.size, this.phase, this.twinkles);
  final Offset at; // y is 0 at the top of the screen and 1 at the water
  final double size, phase;
  final bool twinkles;
}

class StoryGlint {
  StoryGlint(this.shape, this.phase);
  final RRect shape;
  final double phase;
}

class StoryMonth {
  StoryMonth(this.height) {
    final h = height, w = 20 + h * .2, cap = h * .34;
    Path p(List<Offset> points) => Path()..addPolygon(points, true);
    left = p([
      Offset(-w, 0), Offset(-w * .52, -h * .44), Offset(0, -h), Offset.zero, //
    ]);
    right = p([
      Offset(w, 0),
      Offset(w * .46, -h * .5),
      Offset(0, -h),
      Offset(-w * .08, -h * .55),
      Offset(w * .1, -h * .3),
      Offset.zero,
    ]);
    snow = p([
      Offset(0, -h),
      for (final (x, y) in const [
        (-.86, .92), (-.42, .7), (-.1, 1.0), (.3, .72), (.8, .9), //
      ])
        Offset(x * w * .34, -h + cap * y),
    ]);
  }
  final double height;
  late final Path left, right, snow;
}

/// The parts of the landscape that depend on how wide the screen is. Made once
/// per screen size.
class StoryLand {
  StoryLand(this.width)
      : left = 201 - width / 2,
        right = 201 + width / 2 {
    final r = Chance(11);
    final wide = width / 402;

    stars = [
      for (var i = 0; i < 110 * wide; i++)
        StoryStar(Offset(r(left, right), r(.01, .78)), r(.6, 1.7), r(0, 6),
            i % 3 == 0),
    ];

    far = ridge(left, right + width * .4, 470, 74, .6, 1, r);
    middle = ridge(left, right + width * .7, 512, 84, 2.4, 1.15, r);
    near = ridge(left, right + width, 545, 58, 4.2, 1.3, r);

    shoreTrees = Path();
    for (var x = left - 10; x < right + width * .4; x += r(9, 22)) {
      addPine(shoreTrees, x, 566, r(20, 52), r);
    }

    clouds = Path();
    void cloud(double x, double y, double w) {
      for (final b in [
        Rect.fromLTWH(x, y, w, 8),
        Rect.fromLTWH(x + w * .2, y - 9, w * .5, 8),
        Rect.fromLTWH(x + w * .35, y + 9, w * .55, 7),
      ]) {
        clouds.addRRect(RRect.fromRectAndRadius(b, const Radius.circular(4)));
      }
    }

    cloud(left + 20, 322, 90);
    cloud(right - 110, 296, 76);
    cloud(right + 38, 350, 100);
    cloud(170, 388, 56);
    if (wide > 1.3) cloud(left - 60 + width * .28, 270, 80);

    glints = [
      for (var i = 0; i < 46 * wide; i++)
        () {
          // starts below the letters of the months
          final y = 585 + math.pow(r(), 1.4) * 135;
          return StoryGlint(
              RRect.fromRectAndRadius(
                  Rect.fromLTWH(r(left - 20, right - 12), y.toDouble(),
                      r(14, 60) * (y - 520) / 90, 1 + (y - 560) / 70),
                  const Radius.circular(1.5)),
              r(0, 6));
        }(),
    ];

    // the beach goes under all three slides
    double sx(double slide) => left + slide * width;
    shore = Path()
      ..moveTo(sx(0), 874)
      ..lineTo(sx(0), 764)
      ..cubicTo(sx(.3), 744, sx(.65), 752, sx(1), 740)
      ..cubicTo(sx(1.17), 716, sx(1.34), 706, sx(1.52), 708)
      ..cubicTo(sx(1.74), 712, sx(1.89), 722, sx(2), 716)
      ..cubicTo(sx(2.24), 700, sx(2.69), 700, sx(3), 716)
      ..lineTo(sx(3), 874)
      ..close();
    grass = Path();
    final tuft = shape('M-7,0 Q-6,-9 -10,-13 Q-2,-9 -1,0 Q0,-12 3,-18 '
        'Q3,-8 4,0 Q7,-8 12,-10 Q8,-4 8,0Z');
    for (var x = sx(1.1); x < sx(3); x += r(30, 64)) {
      grass.addPath(tuft, Offset(x, x < sx(2) ? 716 : 711));
    }

    // tall trees at the edges of each slide, as a frame
    closeTrees = [
      _frame([(-14, 800, 250), (34, 806, 130)], [(6, 806, 210)], r),
      _frame([(0, 790, 215), (36, 800, 150)], [(-8, 800, 200)], r),
      _frame([(7, 806, 215), (-25, 806, 150)], [(25, 800, 190)], r),
    ];
    islandTrees = Path();
    for (final (x, y, h) in const [
      (-172.0, -24.0, 112.0), (-150.0, -36.0, 74.0), //
      (176.0, -22.0, 126.0), (155.0, -37.0, 80.0),
    ]) {
      addPine(islandTrees, x, y, h, r);
    }
  }

  /// How much of the landscape one slide shows, and its edges.
  final double width, left, right;

  late final List<StoryStar> stars;
  late final List<StoryGlint> glints;
  late final Path far, middle, near, shoreTrees, clouds, shore, grass;
  late final Path islandTrees;
  late final List<Path> closeTrees;

  static const _heights = [
    52.0, 74.0, 66.0, 92.0, 82.0, 112.0, 98.0, 126.0, 112.0, 146.0, 136.0, //
    186.0,
  ];
  late final months = [for (final h in _heights) StoryMonth(h)];

  Path _frame(List<(double, double, double)> atLeft,
      List<(double, double, double)> atRight, Chance r) {
    final path = Path();
    for (final (x, y, h) in atLeft) {
      addPine(path, left + x, y, h, r);
    }
    for (final (x, y, h) in atRight) {
      addPine(path, right + x, y, h, r);
    }
    return path;
  }

  final _texts = <(String, double, FontWeight, Color), TextPainter>{};

  TextPainter text(String s, double size, FontWeight weight, Color color) {
    TextPainter make() => TextPainter(
          text: TextSpan(
              text: s,
              style: GoogleFonts.figtree(
                  fontSize: size, fontWeight: weight, color: color)),
          textDirection: TextDirection.ltr,
        )..layout();
    // letters that fade have a new colour every time, so they are not kept
    if (color.a < 1) return make();
    return _texts[(s, size, weight, color)] ??= make();
  }

  /// Measure the words again, after their font has loaded.
  void fontsLoaded() => _texts.clear();
}

/// A little paper grain, repeated over the whole picture.
Future<ui.Image> makeGrain() {
  const side = 128;
  final random = math.Random(3);
  final pixels = Uint8List(side * side * 4);
  for (var i = 0; i < pixels.length; i += 4) {
    // black or white, at most 3% strong (colours are multiplied by it)
    final alpha = random.nextInt(8);
    final value = random.nextBool() ? alpha : 0;
    pixels[i] = pixels[i + 1] = pixels[i + 2] = value;
    pixels[i + 3] = alpha;
  }
  return ui.ImmutableBuffer.fromUint8List(pixels).then((buffer) async {
    final image = ui.ImageDescriptor.raw(buffer,
        width: side, height: side, pixelFormat: ui.PixelFormat.rgba8888);
    final codec = await image.instantiateCodec();
    return (await codec.getNextFrame()).image;
  });
}
