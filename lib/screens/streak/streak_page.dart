import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';

import 'package:deer_bookclub_app/services/streak_service.dart';
import 'package:deer_bookclub_app/widgets/buttons/gradient_button.dart';
import 'package:deer_bookclub_app/widgets/headers/go_back_header_tab.dart';
import 'package:deer_bookclub_app/widgets/streak/acorn_icon.dart';
import 'package:deer_bookclub_app/widgets/streak/animated_flame.dart';
import 'package:deer_bookclub_app/widgets/streak/today_reading.dart';
import 'package:deer_bookclub_app/widgets/streak/week_row.dart';
import 'package:deer_bookclub_app/services/image_cache.dart';
import 'package:deer_bookclub_app/widgets/theme/app_colors.dart';

class StreakPage extends StatefulWidget {
  final StreakSummary summary;

  /// true right after reading: counts up, check pops in, "Done" button shown.
  final bool celebrate;

  const StreakPage({super.key, required this.summary, this.celebrate = false});

  @override
  State<StreakPage> createState() => _StreakPageState();
}

class _StreakPageState extends State<StreakPage> {
  static const pink = Color(0xFFE74265);

  bool _month = false;
  late Future<List<PeriodBook>> _books;

  StreakSummary get s => widget.summary;

  DateTime _from(bool month) {
    final t = DateTime.parse(s.today);
    return month
        ? DateTime(t.year, t.month, 1)
        : DateTime(t.year, t.month, t.day - (t.weekday % 7));
  }

  @override
  void initState() {
    super.initState();
    if (widget.celebrate) HapticFeedback.mediumImpact();
    _books = StreakService.books(_from(false));
  }

  void _setPeriod(bool month) {
    if (_month == month) return;
    setState(() {
      _month = month;
      _books = StreakService.books(_from(month));
    });
  }

  String get _message {
    if (s.acornsToday > 0) return '+${s.acornsToday} acorn for your bookclub!';
    if (s.current >= 7) return 'Keep reading every day to keep earning acorns!';
    if (s.current == 0) return 'Read a page today to start a streak.';
    final left = 7 - s.current;
    return '$left more ${left == 1 ? 'day' : 'days'} in a row and you start earning acorns.';
  }

  @override
  Widget build(BuildContext context) {
    final startCount =
        widget.celebrate && s.readToday && s.current > 0 ? s.current - 1 : s.current;

    return Scaffold(
      backgroundColor: context.colors.page,
      body: Stack(
        children: [
          SafeArea(
            child: SingleChildScrollView(
              padding: EdgeInsets.fromLTRB(24, 80, 24, widget.celebrate ? 130 : 40),
              child: Column(
                children: [
                  AnimatedFlame(size: 150, lit: s.current > 0),
                  const SizedBox(height: 10),
                  TweenAnimationBuilder<int>(
                    tween: IntTween(begin: startCount, end: s.current),
                    duration: const Duration(milliseconds: 900),
                    builder: (_, v, __) => Text(
                      '$v',
                      style: GoogleFonts.breeSerif(
                          fontSize: 84, color: context.colors.accent, height: 1.05),
                    ),
                  ),
                  Text('Current streak',
                      style: GoogleFonts.breeSerif(fontSize: 18)),
                  const SizedBox(height: 28),
                  StreakWeekRow(
                    days: s.days,
                    today: s.today,
                    animateToday: widget.celebrate,
                  ),
                  const SizedBox(height: 26),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      if (s.acornsToday > 0) ...[
                        const AcornIcon(size: 20),
                        const SizedBox(width: 8),
                      ],
                      Flexible(
                        child: Text(
                          _message,
                          textAlign: TextAlign.center,
                          style: GoogleFonts.figtree(fontSize: 13),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  Text(
                    'Longest streak: ${s.longest} ${s.longest == 1 ? 'day' : 'days'}',
                    style: GoogleFonts.figtree(fontSize: 12, color: context.colors.textFaint),
                  ),
                  const SizedBox(height: 30),
                  const TodayReading(),
                  const SizedBox(height: 34),
                  _booksSection(),
                ],
              ),
            ),
          ),
          GoBackHeaderTab(
            pageName: 'Streak',
            goBackLabel: widget.celebrate ? 'Close' : 'Go Back',
            onPressed: () => Navigator.pop(context),
          ),
          if (widget.celebrate)
            Positioned(
              left: 26,
              right: 26,
              bottom: 34,
              child: GradientButton(
                label: 'Done',
                onPressed: () => Navigator.pop(context),
              ),
            ),
        ],
      ),
    );
  }

  Widget _booksSection() {
    Widget chip(String label, bool selected, VoidCallback onTap) => GestureDetector(
          onTap: onTap,
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 7),
            decoration: BoxDecoration(
              color: selected ? pink : context.colors.card,
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: context.colors.accent),
            ),
            child: Text(label,
                style: GoogleFonts.figtree(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: selected ? Colors.white : context.colors.accent)),
          ),
        );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('Books you read', style: GoogleFonts.breeSerif(fontSize: 15)),
        const SizedBox(height: 10),
        Row(children: [
          chip('This week', !_month, () => _setPeriod(false)),
          const SizedBox(width: 8),
          chip('This month', _month, () => _setPeriod(true)),
        ]),
        const SizedBox(height: 14),
        FutureBuilder<List<PeriodBook>>(
          future: _books,
          builder: (context, snap) {
            if (snap.connectionState != ConnectionState.done) {
              return Padding(
                padding: EdgeInsets.all(20),
                child: Center(child: CircularProgressIndicator(color: context.colors.accent)),
              );
            }
            final list = snap.data ?? const <PeriodBook>[];
            if (snap.hasError || list.isEmpty) {
              return Padding(
                padding: const EdgeInsets.symmetric(vertical: 12),
                child: Text(
                  snap.hasError
                      ? 'Could not load your books.'
                      : 'No reading ${_month ? 'this month' : 'this week'} yet.',
                  style: GoogleFonts.figtree(fontSize: 13, color: context.colors.textFaint),
                ),
              );
            }
            return Column(children: [for (final b in list) _bookTile(b)]);
          },
        ),
      ],
    );
  }

  Widget _bookTile(PeriodBook b) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Row(
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(6),
            child: SizedBox(
              width: 42,
              height: 62,
              child: (b.coverUrl != null && b.coverUrl!.isNotEmpty)
                  ? Image(image: netImage(b.coverUrl!),
                      fit: BoxFit.cover,
                      errorBuilder: (_, __, ___) => Image.asset(
                          'assets/bookplaceholder.png',
                          fit: BoxFit.cover))
                  : Image.asset('assets/bookplaceholder.png', fit: BoxFit.cover),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(b.title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: GoogleFonts.breeSerif(fontSize: 13)),
                Text(b.author,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: GoogleFonts.figtree(fontSize: 11, color: context.colors.textFaint)),
                const SizedBox(height: 6),
                Text(
                  '${b.daysRead} ${b.daysRead == 1 ? 'day' : 'days'}  •  ${(b.progress * 100).round()}%',
                  style: GoogleFonts.figtree(fontSize: 12, color: context.colors.accent),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}