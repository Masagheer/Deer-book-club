import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';

import 'package:deer_bookclub_app/services/app_stats.dart';
import 'package:deer_bookclub_app/widgets/settings/settings_group.dart';
import 'package:deer_bookclub_app/widgets/settings/settings_list_page.dart';
import 'package:deer_bookclub_app/widgets/theme/app_colors.dart';

const _months = [
  'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', //
  'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec',
];
String _date(DateTime d) => '${d.day} ${_months[d.month - 1]}';
String _count(int n, String one, [String? many]) =>
    '$n ${n == 1 ? one : many ?? '${one}s'}';

/// How many people use the app, how many stay, and what goes wrong. Only for
/// the accounts in the app_admins table.
class AppStatsPage extends StatefulWidget {
  const AppStatsPage({super.key});

  @override
  State<AppStatsPage> createState() => _AppStatsPageState();
}

class _AppStatsPageState extends State<AppStatsPage> {
  AppStats? _stats;
  bool _failed = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    if (_failed) setState(() => _failed = false);
    try {
      final stats = await AppStats.load();
      if (mounted) setState(() => _stats = stats);
    } catch (e) {
      debugPrint('APP STATS ERROR: $e');
      if (mounted) setState(() => _failed = true);
    }
  }

  List<Widget> _content(AppStats s) => [
        _Section(
          title: 'People using the app',
          note: 'Accounts that opened it. Counting began on ${_date(s.since)}.',
          child: Column(
            children: [
              _Numbers([
                (s.activeToday, 'today'),
                (s.activeWeek, 'last 7 days'),
                (s.activeMonth, 'last 30 days'),
              ]),
              const SizedBox(height: 18),
              DailyPeopleChart(days: s.daily),
            ],
          ),
        ),
        _Section(
          title: 'Do people stay?',
          note: 'Of the people who joined at least that long ago, how many '
              'opened the app again that many days later, or after.',
          child: Column(
            children: [
              for (final r in s.retention)
                _Share(
                  label: r.days == 1 ? 'After 1 day' : 'After ${r.days} days',
                  part: r.stayed,
                  whole: r.joined,
                  empty: 'Nobody joined that long ago yet',
                ),
            ],
          ),
        ),
        _Section(
          title: 'From install to reading',
          note: 'New in the last 30 days.',
          child: Column(
            children: [
              _Share(
                label: 'New phones where someone signed in',
                part: s.phonesSignedIn,
                whole: s.newPhones,
                empty: 'No new phones yet',
              ),
              _Share(
                label: 'New accounts in a bookclub',
                part: s.inClub,
                whole: s.newAccounts,
                empty: 'No new accounts yet',
              ),
              _Share(
                label: 'New accounts that started reading',
                part: s.reading,
                whole: s.newAccounts,
                empty: 'No new accounts yet',
              ),
            ],
          ),
        ),
        _Section(
          title: 'Accounts',
          child: Column(
            children: [
              _Line('All accounts', s.accounts),
              _Line('New in the last 7 days', s.newWeek),
              _Line('New in the last 30 days', s.newMonth),
              _Line('Deleted in the last 30 days', s.deletedMonth),
              _Line('Stopped opening the app, for 30 days or more', s.quiet),
            ],
          ),
        ),
        _Section(
          title: 'Reading',
          child: Column(
            children: [
              _Line('People who read in the last 7 days', s.readersWeek),
              _Line('Bookclubs with reading or comments in the last 7 days',
                  s.clubsActiveWeek),
              _Line('All bookclubs', s.clubs),
            ],
          ),
        ),
        _Section(
          title: 'Errors',
          note: s.phonesWeek == 0
              ? 'From the last 30 days.'
              : 'Something broke on ${s.phonesBrokeWeek} of '
                  '${_count(s.phonesWeek, 'phone')} in the last 7 days. '
                  'The list goes back 30 days. Tap one for the details.',
          child: s.errors.isEmpty
              ? Text('No errors. Everything is working.',
                  style: GoogleFonts.figtree(
                      fontSize: 15, color: context.colors.text))
              : Column(children: [for (final e in s.errors) _ErrorRow(e)]),
        ),
        _Section(
          title: 'Not counted here',
          child: Text(
            'When a phone closes the app because of a crash, or someone '
            'uninstalls it, the app can\'t tell us. The stores can: look in '
            'Play Console under Android vitals and Statistics, and in App '
            'Store Connect under Analytics.',
            style: GoogleFonts.figtree(
                fontSize: 14, height: 1.45, color: context.colors.textSoft),
          ),
        ),
      ];

  @override
  Widget build(BuildContext context) {
    final stats = _stats;
    return SettingsListPage(
      pageName: 'App Stats',
      failedTitle: 'Couldn\'t load the stats',
      failed: _failed,
      onRetry: _load,
      children: stats == null ? null : _content(stats),
    );
  }
}

class _Section extends StatelessWidget {
  final String title;
  final String? note;
  final Widget child;
  const _Section({required this.title, this.note, required this.child});

  @override
  Widget build(BuildContext context) => SettingsGroup(
        title: title,
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 28),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (note != null)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 14),
                    child: Text(note!,
                        style: GoogleFonts.figtree(
                            fontSize: 13,
                            height: 1.4,
                            color: context.colors.textSoft)),
                  ),
                child,
              ],
            ),
          ),
        ],
      );
}

/// Big numbers next to each other.
class _Numbers extends StatelessWidget {
  final List<(int, String)> items;
  const _Numbers(this.items);

  @override
  Widget build(BuildContext context) => Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          for (final (n, label) in items)
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('$n',
                      style: GoogleFonts.figtree(
                          fontSize: 30,
                          height: 1.1,
                          fontWeight: FontWeight.w600,
                          color: context.colors.text)),
                  Text(label,
                      style: GoogleFonts.figtree(
                          fontSize: 13, color: context.colors.textSoft)),
                ],
              ),
            ),
        ],
      );
}

class _Line extends StatelessWidget {
  final String label;
  final int value;
  const _Line(this.label, this.value);

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 6),
        child: Row(
          children: [
            Expanded(
              child: Text(label,
                  style: GoogleFonts.figtree(
                      fontSize: 15, height: 1.3, color: context.colors.text)),
            ),
            const SizedBox(width: 16),
            Text('$value',
                style: GoogleFonts.figtree(
                    fontSize: 16,
                    fontWeight: FontWeight.w600,
                    color: context.colors.text)),
          ],
        ),
      );
}

/// A part of a whole, with the people behind the percentage: with few users
/// "50%" alone would say too much.
class _Share extends StatelessWidget {
  final String label;
  final int part, whole;
  final String empty;
  const _Share({
    required this.label,
    required this.part,
    required this.whole,
    required this.empty,
  });

  @override
  Widget build(BuildContext context) {
    final share = whole == 0 ? 0.0 : part / whole;
    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(label,
                    style: GoogleFonts.figtree(
                        fontSize: 15, color: context.colors.text)),
              ),
              if (whole > 0)
                Text('${(share * 100).round()}%',
                    style: GoogleFonts.figtree(
                        fontSize: 16,
                        fontWeight: FontWeight.w600,
                        color: context.colors.text)),
            ],
          ),
          const SizedBox(height: 6),
          ClipRRect(
            borderRadius: BorderRadius.circular(4),
            child: LinearProgressIndicator(
              value: share,
              minHeight: 8,
              color: context.colors.accent,
              backgroundColor: context.colors.track,
            ),
          ),
          const SizedBox(height: 4),
          Text(whole == 0 ? empty : '$part of $whole',
              style: GoogleFonts.figtree(
                  fontSize: 13, color: context.colors.textSoft)),
        ],
      ),
    );
  }
}

/// People per day, one bar a day. Touch or slide over it to read a day.
class DailyPeopleChart extends StatefulWidget {
  final List<({DateTime day, int people})> days;
  const DailyPeopleChart({super.key, required this.days});

  @override
  State<DailyPeopleChart> createState() => _DailyPeopleChartState();
}

class _DailyPeopleChartState extends State<DailyPeopleChart> {
  static const _height = 110.0;
  int? _picked;

  @override
  Widget build(BuildContext context) {
    final days = widget.days;
    if (days.isEmpty) return const SizedBox.shrink();
    final most = days.map((d) => d.people).reduce((a, b) => a > b ? a : b);
    final shown = _picked ?? days.length - 1;
    final small =
        GoogleFonts.figtree(fontSize: 12, color: context.colors.textSoft);
    return Semantics(
      label: 'People each day for the last ${days.length} days, '
          'at most $most in a day',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            '${shown == days.length - 1 ? 'Today' : _date(days[shown].day)}: '
            '${_count(days[shown].people, 'person', 'people')}',
            style: GoogleFonts.figtree(
                fontSize: 14,
                fontWeight: FontWeight.w600,
                color: context.colors.text),
          ),
          const SizedBox(height: 10),
          LayoutBuilder(builder: (context, box) {
            final slot = box.maxWidth / days.length;
            void pick(double x) => setState(() =>
                _picked = (x ~/ slot).clamp(0, days.length - 1));
            return GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTapDown: (d) => pick(d.localPosition.dx),
              onHorizontalDragUpdate: (d) => pick(d.localPosition.dx),
              child: Container(
                height: _height,
                decoration: BoxDecoration(
                  border: Border(
                      bottom: BorderSide(color: context.colors.divider)),
                ),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    for (var i = 0; i < days.length; i++)
                      SizedBox(
                        width: slot,
                        child: Container(
                          margin: const EdgeInsets.symmetric(horizontal: 1),
                          height: most == 0
                              ? 0
                              : (_height - 4) * days[i].people / most,
                          decoration: BoxDecoration(
                            color: context.colors.accent.withValues(
                                alpha:
                                    _picked == null || _picked == i ? 1 : 0.4),
                            borderRadius: const BorderRadius.vertical(
                                top: Radius.circular(4)),
                          ),
                        ),
                      ),
                  ],
                ),
              ),
            );
          }),
          const SizedBox(height: 6),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(_date(days.first.day), style: small),
              Text('Most in a day: $most', style: small),
              Text('Today', style: small),
            ],
          ),
        ],
      ),
    );
  }
}

class _ErrorRow extends StatelessWidget {
  final AppErrorLine error;
  const _ErrorRow(this.error);

  String get _where => error.platforms
      .map((p) => switch (p) { 'ios' => 'iPhone', 'android' => 'Android', _ => p })
      .join(' and ');

  void _open(BuildContext context) => showModalBottomSheet<void>(
        context: context,
        isScrollControlled: true,
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(26)),
        ),
        builder: (context) => _ErrorSheet(error, _where),
      );

  @override
  Widget build(BuildContext context) => InkWell(
        onTap: () => _open(context),
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 10),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(
                error.uncaught
                    ? Icons.error_outline_rounded
                    : Icons.warning_amber_rounded,
                size: 22,
                color: error.uncaught
                    ? context.colors.error
                    : context.colors.textSoft,
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(error.message,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: GoogleFonts.figtree(
                            fontSize: 14.5,
                            height: 1.3,
                            color: context.colors.text)),
                    const SizedBox(height: 3),
                    Text(
                      '${error.uncaught ? 'Broke' : 'Didn\'t work'} '
                      '${_count(error.times, 'time')} on '
                      '${_count(error.phones, 'phone')}, last on '
                      '${_date(error.lastSeen)}',
                      style: GoogleFonts.figtree(
                          fontSize: 13, color: context.colors.textSoft),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      );
}

class _ErrorSheet extends StatelessWidget {
  final AppErrorLine error;
  final String where;
  const _ErrorSheet(this.error, this.where);

  String get _facts => '$where, app version ${error.version}. '
      '${_count(error.times, 'time')} on ${_count(error.phones, 'phone')}.';

  @override
  Widget build(BuildContext context) => SafeArea(
        top: false,
        left: false,
        right: false,
        child: ConstrainedBox(
          constraints: BoxConstraints(
              maxHeight: MediaQuery.sizeOf(context).height * 0.8),
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(22, 26, 22, 16),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(error.uncaught ? 'Something broke' : 'Something didn\'t work',
                    style: GoogleFonts.breeSerif(
                        fontSize: 22, color: context.colors.text)),
                const SizedBox(height: 6),
                Text(_facts,
                    style: GoogleFonts.figtree(
                        fontSize: 14, color: context.colors.textSoft)),
                const SizedBox(height: 16),
                Text(error.message,
                    style: GoogleFonts.figtree(
                        fontSize: 15, height: 1.4, color: context.colors.text)),
                if (error.stack != null) ...[
                  const SizedBox(height: 12),
                  Text(error.stack!,
                      maxLines: 12,
                      overflow: TextOverflow.ellipsis,
                      style: GoogleFonts.figtree(
                          fontSize: 12,
                          height: 1.4,
                          color: context.colors.textSoft)),
                ],
                const SizedBox(height: 12),
                Align(
                  alignment: Alignment.centerRight,
                  child: TextButton.icon(
                    onPressed: () async {
                      await Clipboard.setData(ClipboardData(
                          text: '${error.message}\n$_facts\n\n'
                              '${error.stack ?? ''}'));
                      if (context.mounted) Navigator.pop(context);
                    },
                    icon: const Icon(Icons.copy_rounded, size: 18),
                    label: const Text('Copy to send to Claude'),
                    style: TextButton.styleFrom(
                      foregroundColor: context.colors.accent,
                      textStyle: GoogleFonts.figtree(
                          fontSize: 15, fontWeight: FontWeight.w600),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      );
}
