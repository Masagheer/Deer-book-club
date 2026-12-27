import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';

import 'package:deer_bookclub_app/models/year_end.dart';
import 'package:deer_bookclub_app/screens/year_end/recap/recap_look.dart';
import 'package:deer_bookclub_app/screens/year_end/recap/recap_story.dart';
import 'package:deer_bookclub_app/widgets/animations/fade_slide_in.dart';
import 'package:deer_bookclub_app/widgets/theme/brand_colors.dart';
import 'package:deer_bookclub_app/widgets/year_end/avatar_pile.dart';
import 'package:deer_bookclub_app/widgets/year_end/book_cover.dart';
import 'package:deer_bookclub_app/widgets/year_end/confetti.dart';

/// Draws one slide. Everything is laid out for [_width] and then scaled to the
/// phone, so it fits on any screen.
class RecapSlideView extends StatelessWidget {
  final RecapSlide slide;
  final RecapLook look;
  final int index;
  final VoidCallback onGuessed;

  static const _width = 330.0;

  const RecapSlideView({
    super.key,
    required this.slide,
    required this.look,
    required this.index,
    required this.onGuessed,
  });

  @override
  Widget build(BuildContext context) {
    final s = slide;
    final body = switch (s) {
      OpeningSlide() => _opening(s),
      NumberSlide() => _number(s),
      ShelfSlide() => _shelf(s),
      OutcomeSlide() => _Outcomes(s),
      GenreSlide() => _Genres(s),
      VersusSlide() => _versus(s),
      GuessSlide() => _Guess(s, look, onGuessed),
      BookSlide() => _book(s),
      PeopleSlide() => _people(s),
      CommentSlide() => _comment(s),
      FinaleSlide() => _finale(s),
    };
    final party = s is BookSlide && (s.vote || s.award == 'Highest rated');
    return Stack(
      children: [
        Positioned.fill(
          child: RecapBackdrop(look: look, pattern: index),
        ),
        Positioned.fill(
          child: SafeArea(
            child: Padding(
              // room for the bars and names above, the reactions below
              padding: const EdgeInsets.fromLTRB(24, 64, 24, 84),
              child: FittedBox(
                child: SizedBox(
                  width: _width,
                  child: MediaQuery.withClampedTextScaling(
                    maxScaleFactor: 1.2,
                    child: body,
                  ),
                ),
              ),
            ),
          ),
        ),
        if (party) const Positioned.fill(child: Confetti()),
      ],
    );
  }

  // ───────────── text ─────────────

  Widget _big(String text, {double size = 40, int delay = 0, Color? color}) =>
      FadeSlideIn(
        delayMs: delay,
        child: Text(
          text,
          textAlign: TextAlign.center,
          style: GoogleFonts.breeSerif(
            fontSize: size,
            height: 1.12,
            color: color ?? look.ink,
          ),
        ),
      );

  Widget _small(String text, {double size = 17, int delay = 0}) => FadeSlideIn(
    delayMs: delay,
    child: Text(
      text,
      textAlign: TextAlign.center,
      style: GoogleFonts.figtree(fontSize: size, height: 1.4, color: look.soft),
    ),
  );

  Widget _chip(String text, {int delay = 0}) => FadeSlideIn(
    delayMs: delay,
    child: Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 7),
      decoration: BoxDecoration(
        color: look.ink,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        text,
        textAlign: TextAlign.center,
        style: GoogleFonts.figtree(
          fontSize: 14,
          fontWeight: FontWeight.w600,
          color: look.paper,
        ),
      ),
    ),
  );

  Widget _column(List<Widget> children) =>
      Column(mainAxisSize: MainAxisSize.min, children: children);

  static const _gap = SizedBox(height: 18);

  /// 'A, B and C', cut short when a lot of them tied.
  static String _join(List<String> names) {
    if (names.length == 1) return names.first;
    if (names.length > 3) {
      return '${names.take(2).join(', ')} and ${names.length - 2} more';
    }
    return '${names.sublist(0, names.length - 1).join(', ')} and ${names.last}';
  }

  // ───────────── slides ─────────────

  Widget _opening(OpeningSlide s) => _column([
    CoverFan(s.covers, coverWidth: 116),
    const SizedBox(height: 28),
    _small(s.clubName, size: 20, delay: 500),
    const SizedBox(height: 6),
    _big('Our ${s.year}\nin books', size: 54, delay: 700),
    _gap,
    _small('Turn the page. It was quite a year.', delay: 1200),
  ]);

  Widget _number(NumberSlide s) => _column([
    _small(s.lead, size: 24, delay: 150),
    const SizedBox(height: 4),
    FittedBox(child: CountUp(s.value, size: 112, color: look.ink)),
    _big(s.unit, size: 34, delay: 500),
    _gap,
    _small(s.note, delay: 1700),
    if (s.versus != null) ...[_gap, _chip(s.versus!, delay: 2100)],
  ]);

  Widget _shelf(ShelfSlide s) {
    final n = s.books.length;
    final shown = s.books.take(12).toList();
    final perRow = n <= 3 ? 3 : 4;
    final width = perRow == 3 ? 92.0 : 68.0;
    return _column([
      _small('This year we finished', size: 22),
      FittedBox(
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.baseline,
          textBaseline: TextBaseline.alphabetic,
          children: [
            CountUp(n, size: 84, color: look.ink),
            const SizedBox(width: 10),
            Text(
              n == 1 ? 'book' : 'books',
              style: GoogleFonts.breeSerif(fontSize: 38, color: look.ink),
            ),
          ],
        ),
      ),
      const SizedBox(height: 14),
      for (var i = 0; i < shown.length; i += perRow) ...[
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            for (final (j, b) in shown.skip(i).take(perRow).indexed)
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 5),
                child: _Drop(
                  delayMs: 400 + (i + j) * 110,
                  child: BookCover(b, width: width),
                ),
              ),
          ],
        ),
        FadeSlideIn(
          child: Container(
            height: 7,
            margin: const EdgeInsets.only(bottom: 14),
            decoration: BoxDecoration(
              color: look.ink,
              borderRadius: BorderRadius.circular(3),
            ),
          ),
        ),
      ],
      if (n > shown.length) _small('and ${n - shown.length} more', delay: 1500),
      if (s.versus != null) _chip(s.versus!, delay: 1700),
    ]);
  }

  Widget _versus(VersusSlide s) {
    Widget side(
      String label,
      List<YearEndBook> books,
      String note,
      int delay,
      double from,
    ) => Expanded(
      child: _SlideIn(
        from: from,
        delayMs: delay,
        child: Column(
          children: [
            Text(
              label,
              textAlign: TextAlign.center,
              style: GoogleFonts.figtree(
                fontSize: 15,
                fontWeight: FontWeight.w600,
                color: look.soft,
              ),
            ),
            const SizedBox(height: 10),
            SizedBox(
              height: 206,
              child: Center(
                child: books.length == 1
                    ? BookCover(books.first, width: 118)
                    : CoverFan(books, coverWidth: 72),
              ),
            ),
            const SizedBox(height: 10),
            Text(
              _join([for (final b in books) b.title]),
              textAlign: TextAlign.center,
              maxLines: 3,
              overflow: TextOverflow.ellipsis,
              style: GoogleFonts.breeSerif(
                fontSize: 18,
                height: 1.2,
                color: look.ink,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              note,
              textAlign: TextAlign.center,
              style: GoogleFonts.figtree(fontSize: 14, color: look.soft),
            ),
          ],
        ),
      ),
    );
    return _column([
      _big(s.title, size: 36),
      const SizedBox(height: 26),
      Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          side(s.leftLabel, s.left, s.leftNote, 350, -1),
          const SizedBox(width: 18),
          side(s.rightLabel, s.right, s.rightNote, 1100, 1),
        ],
      ),
    ]);
  }

  Widget _book(BookSlide s) => _column([
    if (s.vote) ...[_chip('Your club voted'), const SizedBox(height: 14)],
    _big(s.award, size: 38, delay: 100),
    if (s.quote != null) ...[
      const SizedBox(height: 8),
      _small('“${s.quote}”', delay: 350),
    ],
    const SizedBox(height: 24),
    _Reveal(
      child: s.tie
          ? CoverFan(s.winners, coverWidth: 118)
          : BookCover(s.winners.first, width: 158),
    ),
    const SizedBox(height: 20),
    if (s.tie) ...[
      _chip('It\'s a tie!', delay: 1400),
      const SizedBox(height: 10),
    ],
    _big(
      _join([for (final b in s.winners) b.title]),
      size: s.tie ? 21 : 26,
      delay: 1500,
    ),
    if (!s.tie && s.winners.first.author.isNotEmpty)
      _small('by ${s.winners.first.author}', size: 15, delay: 1600),
    const SizedBox(height: 8),
    _small(s.detail, delay: 1800),
    if (s.runnersUp.isNotEmpty) ...[
      const SizedBox(height: 16),
      for (final (i, (b, v)) in s.runnersUp.indexed)
        FadeSlideIn(
          delayMs: 2100 + i * 150,
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 4),
            child: Row(
              children: [
                BookCover(b, width: 24),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    b.title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: GoogleFonts.figtree(fontSize: 14, color: look.ink),
                  ),
                ),
                Text(
                  '$v ${v == 1 ? 'vote' : 'votes'}',
                  style: GoogleFonts.figtree(fontSize: 14, color: look.soft),
                ),
              ],
            ),
          ),
        ),
    ],
  ]);

  Widget _people(PeopleSlide s) {
    final shown = s.winners.take(4).toList();
    return _column([
      _big(s.award, size: 42),
      const SizedBox(height: 8),
      _small('“${s.quote}”', delay: 250),
      const SizedBox(height: 26),
      _Reveal(
        child: Wrap(
          spacing: 12,
          runSpacing: 12,
          alignment: WrapAlignment.center,
          children: [
            for (final m in shown)
              RingedAvatar(
                m,
                size: switch (shown.length) {
                  1 => 164,
                  2 => 126,
                  _ => 98,
                },
                ring: look.ink,
              ),
          ],
        ),
      ),
      const SizedBox(height: 20),
      if (s.tie) ...[
        _chip('It\'s a tie!', delay: 1400),
        const SizedBox(height: 10),
      ],
      _big(
        _join([for (final m in s.winners) m.name]),
        size: s.tie ? 25 : 32,
        delay: 1500,
      ),
      const SizedBox(height: 6),
      _small(s.detail, delay: 1750),
    ]);
  }

  Widget _comment(CommentSlide s) => _column([
    _big(s.title, size: 36),
    const SizedBox(height: 24),
    _Reveal(
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.all(22),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: const BorderRadius.only(
            topLeft: Radius.circular(22),
            topRight: Radius.circular(22),
            bottomRight: Radius.circular(22),
            bottomLeft: Radius.circular(4),
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              s.by == null ? '“${s.text}”' : s.text,
              maxLines: 9,
              overflow: TextOverflow.ellipsis,
              style: GoogleFonts.figtree(
                fontSize: 19,
                height: 1.45,
                color: kInk,
              ),
            ),
            if (s.by != null) ...[
              const SizedBox(height: 16),
              Row(
                children: [
                  RingedAvatar(s.by!, size: 34, ring: kBlush),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      s.by!.name,
                      style: GoogleFonts.breeSerif(fontSize: 17, color: kInk),
                    ),
                  ),
                  const Icon(
                    Icons.favorite_rounded,
                    color: kBrandPink,
                    size: 24,
                  ),
                ],
              ),
            ],
          ],
        ),
      ),
    ),
    _gap,
    _small(s.detail, delay: 1500),
  ]);

  Widget _finale(FinaleSlide s) => _column([
    _small(s.clubName, size: 20),
    _big('${s.year}, the end.', size: 44, delay: 150),
    const SizedBox(height: 18),
    if (s.favorite != null) ...[
      _Reveal(child: BookCover(s.favorite!, width: 116)),
      const SizedBox(height: 12),
      _small('Our favorite: ${s.favorite!.title}', size: 16, delay: 1000),
      const SizedBox(height: 16),
    ],
    Wrap(
      alignment: WrapAlignment.center,
      spacing: 10,
      runSpacing: 10,
      children: [
        for (final (i, (value, label)) in s.facts.indexed)
          FadeSlideIn(
            delayMs: 1100 + i * 150,
            child: Container(
              width: 155,
              padding: const EdgeInsets.symmetric(vertical: 10),
              decoration: BoxDecoration(
                color: Colors.black.withValues(alpha: 0.16),
                borderRadius: BorderRadius.circular(14),
              ),
              child: Column(
                children: [
                  Text(
                    value,
                    style: GoogleFonts.breeSerif(
                      fontSize: 30,
                      height: 1.15,
                      color: look.ink,
                    ),
                  ),
                  Text(
                    label,
                    style: GoogleFonts.figtree(fontSize: 14, color: look.soft),
                  ),
                ],
              ),
            ),
          ),
      ],
    ),
    if (s.members.isNotEmpty) ...[
      const SizedBox(height: 20),
      FadeSlideIn(
        delayMs: 1700,
        child: AvatarPile(s.members, size: 42, max: 7),
      ),
    ],
  ]);
}

// ───────────────────────── charts ─────────────────────────

/// How each book went, as one bar per book. The four colours were checked to
/// stay apart for colour-blind readers, and every part also has its number.
class _Outcomes extends StatelessWidget {
  final OutcomeSlide slide;
  const _Outcomes(this.slide);

  static const _finished = Color(0xFF2A78D6);
  static const _dnf = kBrandPink;
  static const _unfinished = Color(0xFFC98500);
  static const _notStarted = Color(0xFFDDD3D6);
  static const _shown = 6;

  @override
  Widget build(BuildContext context) {
    final t = slide.totals;
    final small = GoogleFonts.figtree(fontSize: 14, color: kInkSoft);
    final books = slide.books.take(_shown).toList();

    Widget key(Color c, String label, int n) => Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 11,
          height: 11,
          decoration: BoxDecoration(
            color: c,
            borderRadius: BorderRadius.circular(3),
          ),
        ),
        const SizedBox(width: 6),
        Text('$label  $n', style: small.copyWith(color: kInk)),
      ],
    );

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          'Did we finish them?',
          style: GoogleFonts.breeSerif(fontSize: 34, color: kInk),
        ),
        const SizedBox(height: 12),
        Row(
          children: [
            Expanded(child: _rate(t.completionRate!, 'finished')),
            if (t.dnf > 0) Expanded(child: _rate(t.dnfRate!, 'did not finish')),
          ],
        ),
        if (slide.versus != null) Text(slide.versus!, style: small),
        const SizedBox(height: 18),
        for (final (i, b) in books.indexed)
          FadeSlideIn(
            delayMs: 300 + i * 120,
            child: Padding(
              padding: const EdgeInsets.only(bottom: 11),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    b.book.title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: small.copyWith(
                      color: kInk,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: 4),
                  _bar(b, 600 + i * 120),
                ],
              ),
            ),
          ),
        if (slide.books.length > _shown)
          Text(
            'The totals include all ${slide.books.length} books',
            style: small,
          ),
        const SizedBox(height: 6),
        Wrap(
          alignment: WrapAlignment.center,
          spacing: 16,
          runSpacing: 6,
          children: [
            key(_finished, 'Finished', t.finished),
            if (t.dnf > 0) key(_dnf, 'DNF', t.dnf),
            if (t.unfinished > 0) key(_unfinished, 'Unfinished', t.unfinished),
            if (t.notStarted > 0) key(_notStarted, 'Not started', t.notStarted),
          ],
        ),
      ],
    );
  }

  Widget _rate(int percent, String label) => Column(
    children: [
      CountUp(percent, size: 54, color: kInk, suffix: '%'),
      Text(
        label,
        textAlign: TextAlign.center,
        style: GoogleFonts.figtree(fontSize: 14, color: kInkSoft),
      ),
    ],
  );

  Widget _bar(RecapBook b, int delay) {
    final parts = [
      (b.finished, _finished, Colors.white),
      (b.dnf, _dnf, Colors.white),
      (b.unfinished, _unfinished, kInk),
      (b.notStarted, _notStarted, kInk),
    ].where((p) => p.$1 > 0).toList();
    return Semantics(
      label:
          '${b.finished} finished, ${b.dnf} did not finish, '
          '${b.unfinished} unfinished, ${b.notStarted} not started',
      excludeSemantics: true,
      child: _Grow(
        delayMs: delay,
        builder: (t) => ClipRect(
          child: Align(
            alignment: Alignment.centerLeft,
            widthFactor: t,
            child: SizedBox(
              height: 20,
              child: Row(
                children: [
                  for (final (i, (n, color, ink)) in parts.indexed) ...[
                    if (i > 0) const SizedBox(width: 2),
                    Expanded(
                      flex: n,
                      child: Container(
                        alignment: Alignment.center,
                        decoration: BoxDecoration(
                          color: color,
                          borderRadius: BorderRadius.horizontal(
                            left: Radius.circular(i == 0 ? 4 : 0),
                            right: Radius.circular(
                              i == parts.length - 1 ? 4 : 0,
                            ),
                          ),
                        ),
                        child: Text(
                          '$n',
                          style: GoogleFonts.figtree(
                            fontSize: 12.5,
                            fontWeight: FontWeight.w600,
                            color: ink,
                          ),
                        ),
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _Genres extends StatelessWidget {
  final GenreSlide slide;
  const _Genres(this.slide);

  @override
  Widget build(BuildContext context) {
    final most = slide.genres.first.value;
    final tops = slide.genres.where((g) => g.value == most).length;
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          tops == 1 ? 'We couldn\'t stay away from' : 'A bit of everything',
          textAlign: TextAlign.center,
          style: GoogleFonts.figtree(fontSize: 20, color: kInkSoft),
        ),
        const SizedBox(height: 4),
        FadeSlideIn(
          delayMs: 300,
          child: Text(
            tops == 1 ? slide.genres.first.key : 'Our top genres',
            textAlign: TextAlign.center,
            style: GoogleFonts.breeSerif(
              fontSize: 44,
              height: 1.1,
              color: kBrandDark,
            ),
          ),
        ),
        const SizedBox(height: 26),
        for (final (i, g) in slide.genres.indexed)
          Padding(
            padding: const EdgeInsets.only(bottom: 14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        g.key,
                        style: GoogleFonts.figtree(
                          fontSize: 16,
                          fontWeight: FontWeight.w600,
                          color: kInk,
                        ),
                      ),
                    ),
                    Text(
                      '${g.value} ${g.value == 1 ? 'book' : 'books'}',
                      style: GoogleFonts.figtree(fontSize: 14, color: kInkSoft),
                    ),
                  ],
                ),
                const SizedBox(height: 5),
                _Grow(
                  delayMs: 500 + i * 150,
                  builder: (t) => FractionallySizedBox(
                    widthFactor: g.value / most * t,
                    child: Container(
                      height: 18,
                      decoration: const BoxDecoration(
                        color: kBrandPink,
                        borderRadius: BorderRadius.horizontal(
                          right: Radius.circular(4),
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
      ],
    );
  }
}

// ───────────────────────── guess ─────────────────────────

class _Guess extends StatefulWidget {
  final GuessSlide slide;
  final RecapLook look;
  final VoidCallback onGuessed;
  const _Guess(this.slide, this.look, this.onGuessed);

  @override
  State<_Guess> createState() => _GuessState();
}

class _GuessState extends State<_Guess> {
  String? _pick;

  void _choose(YearEndBook b) {
    if (_pick != null) return;
    HapticFeedback.mediumImpact();
    setState(() => _pick = b.id);
    Future.delayed(const Duration(milliseconds: 1700), () {
      if (mounted) widget.onGuessed();
    });
  }

  @override
  Widget build(BuildContext context) {
    final right = widget.slide.answers.contains(_pick);
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          'Quick, guess!',
          style: GoogleFonts.figtree(fontSize: 20, color: widget.look.soft),
        ),
        const SizedBox(height: 6),
        Text(
          widget.slide.question,
          textAlign: TextAlign.center,
          style: GoogleFonts.breeSerif(
            fontSize: 34,
            height: 1.15,
            color: widget.look.ink,
          ),
        ),
        const SizedBox(height: 28),
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            for (final (i, b) in widget.slide.options.indexed)
              Semantics(
                button: true,
                label: b.title,
                child: GestureDetector(
                  onTap: () => _choose(b),
                  child: _Drop(
                    delayMs: 200 + i * 150,
                    child: AnimatedScale(
                      duration: const Duration(milliseconds: 400),
                      curve: Curves.easeOutBack,
                      scale: _pick == null
                          ? 1
                          : widget.slide.answers.contains(b.id)
                          ? 1.1
                          : 0.88,
                      child: AnimatedOpacity(
                        duration: const Duration(milliseconds: 400),
                        opacity:
                            _pick == null || widget.slide.answers.contains(b.id)
                            ? 1
                            : 0.45,
                        child: BookCover(b, width: 98),
                      ),
                    ),
                  ),
                ),
              ),
          ],
        ),
        const SizedBox(height: 30),
        SizedBox(
          height: 44,
          child: Text(
            _pick == null
                ? 'Tap a book'
                : right
                ? 'You know your club!'
                : 'Not quite!',
            style: GoogleFonts.breeSerif(fontSize: 26, color: widget.look.ink),
          ),
        ),
      ],
    );
  }
}

// ───────────────────────── motion ─────────────────────────

/// Runs a number up from zero.
class CountUp extends StatelessWidget {
  final int value;
  final double size;
  final Color color;
  final String suffix;
  const CountUp(
    this.value, {
    super.key,
    required this.size,
    required this.color,
    this.suffix = '',
  });

  @override
  Widget build(BuildContext context) => _Grow(
    delayMs: 300,
    ms: 1400,
    builder: (t) => Text(
      '${withCommas((value * t).round())}$suffix',
      style: GoogleFonts.breeSerif(fontSize: size, height: 1.1, color: color),
    ),
  );
}

/// 0 to 1, once, after a delay.
class _Grow extends StatelessWidget {
  final int delayMs, ms;
  final Widget Function(double t) builder;
  const _Grow({required this.builder, this.delayMs = 0, this.ms = 800});

  @override
  Widget build(BuildContext context) {
    final total = delayMs + ms;
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: 1),
      duration: Duration(milliseconds: total),
      builder: (_, t, __) => builder(
        Curves.easeOutCubic.transform(
          ((t * total - delayMs) / ms).clamp(0.0, 1.0),
        ),
      ),
    );
  }
}

/// Falls onto the shelf.
class _Drop extends StatelessWidget {
  final int delayMs;
  final Widget child;
  const _Drop({required this.child, this.delayMs = 0});

  @override
  Widget build(BuildContext context) => _Grow(
    delayMs: delayMs,
    ms: 550,
    builder: (t) => Opacity(
      opacity: (t * 2).clamp(0.0, 1.0),
      child: Transform.translate(
        offset: Offset(0, -70 * (1 - Curves.bounceOut.transform(t))),
        child: child,
      ),
    ),
  );
}

/// In from the left (-1) or the right (1).
class _SlideIn extends StatelessWidget {
  final double from;
  final int delayMs;
  final Widget child;
  const _SlideIn({required this.from, required this.child, this.delayMs = 0});

  @override
  Widget build(BuildContext context) => _Grow(
    delayMs: delayMs,
    ms: 600,
    builder: (t) => Opacity(
      opacity: t,
      child: Transform.translate(
        offset: Offset(from * 120 * (1 - t), 0),
        child: Transform.rotate(angle: from * 0.25 * (1 - t), child: child),
      ),
    ),
  );
}

/// The winner: a short wait, then it spins in like a card being turned over.
class _Reveal extends StatelessWidget {
  final Widget child;
  const _Reveal({required this.child});

  @override
  Widget build(BuildContext context) => _Grow(
    delayMs: 650,
    ms: 850,
    builder: (t) => Transform(
      alignment: Alignment.center,
      transform: Matrix4.identity()
        ..setEntry(3, 2, 0.0012)
        ..rotateY((1 - t) * 1.55)
        ..scaleByDouble(0.6 + 0.4 * t, 0.6 + 0.4 * t, 1, 1),
      child: Opacity(opacity: (t * 3).clamp(0.0, 1.0), child: child),
    ),
  );
}
