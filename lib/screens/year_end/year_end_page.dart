import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import 'package:deer_bookclub_app/models/year_end.dart';
import 'package:deer_bookclub_app/screens/year_end/ballot_page.dart';
import 'package:deer_bookclub_app/screens/year_end/recap/recap_player.dart';
import 'package:deer_bookclub_app/screens/year_end/setup_page.dart';
import 'package:deer_bookclub_app/screens/year_end/year_end_scaffold.dart';
import 'package:deer_bookclub_app/services/year_end_live.dart';
import 'package:deer_bookclub_app/services/year_end_service.dart';
import 'package:deer_bookclub_app/widgets/animations/fade_slide_in.dart';
import 'package:deer_bookclub_app/widgets/buttons/gradient_button.dart';
import 'package:deer_bookclub_app/widgets/theme/brand_colors.dart';
import 'package:deer_bookclub_app/widgets/year_end/avatar_pile.dart';
import 'package:deer_bookclub_app/widgets/year_end/book_cover.dart';
import 'package:deer_bookclub_app/widgets/year_end/confetti.dart';
import 'package:deer_bookclub_app/widgets/year_end/countdown.dart';
import 'package:deer_bookclub_app/widgets/theme/app_colors.dart';

/// Where every card and notification leads. Shows whatever the club's round is
/// up to: the lobby, "your vote is in", the countdown, or the recap. Members
/// waiting here see each other arrive.
class YearEndPage extends StatefulWidget {
  final String clubId;
  const YearEndPage({super.key, required this.clubId});

  @override
  State<YearEndPage> createState() => _YearEndPageState();
}

class _YearEndPageState extends State<YearEndPage> {
  YearEndRound? _round;
  YearEndLive? _live;
  bool _loading = true;
  bool _failed = false;
  bool _justVoted = false;
  int _place = 0; // the slide I stopped at in the recap

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _live?.dispose();
    super.dispose();
  }

  Future<void> _load({bool startRecap = false}) async {
    YearEndRound? round;
    var failed = false;
    var place = 0;
    try {
      round = await YearEndService.load(widget.clubId);
      if (round != null) place = await YearEndService.loadPlace(round);
    } catch (e) {
      debugPrint('YEAR-END LOAD ERROR: $e');
      failed = true;
    }
    if (!mounted) return;
    setState(() {
      _loading = false;
      _failed = failed;
      if (!failed) {
        _round = round;
        _place = place;
      }
    });
    if (round == null) return;
    if (ModalRoute.of(context)?.isCurrent ?? true) _goLive(round);
    // everyone waiting here starts together
    if (startRecap && round.recap != null) _watch();
  }

  void _goLive(YearEndRound round) {
    _live?.dispose();
    _live = YearEndLive(round, YearEndPlace.lobby);
    setState(() {});
  }

  /// Someone in the slideshow or voting isn't in the lobby.
  Future<T?> _leaveLobbyFor<T>(Widget page) async {
    setState(() {
      _live?.dispose();
      _live = null;
    });
    final result = await Navigator.push<T>(
      context,
      MaterialPageRoute(builder: (_) => page),
    );
    if (mounted) await _load();
    return result;
  }

  void _watch({bool again = false}) =>
      _leaveLobbyFor(RecapPlayer(round: _round!, start: again ? 0 : _place));

  Future<void> _vote() async {
    final done = await _leaveLobbyFor<bool>(BallotPage(round: _round!));
    if (done == true && mounted) setState(() => _justVoted = true);
  }

  Future<void> _setup() => _leaveLobbyFor(YearEndSetupPage(round: _round!));

  void _showVoters(YearEndRound r) => showModalBottomSheet(
    context: context,
    showDragHandle: true,
    isScrollControlled: true,
    builder: (_) => _VotersSheet(r),
  );

  // ───────────────────────── pieces ─────────────────────────

  Widget _hero(YearEndRound r) => Container(
    width: double.infinity,
    height: 210,
    alignment: Alignment.center,
    decoration: BoxDecoration(
      color: context.colors.cream,
      borderRadius: BorderRadius.circular(18),
      border: Border.all(color: context.colors.pinkTintBorder),
    ),
    child: CoverFan(r.books, coverWidth: 96),
  );

  Widget _hereNow() {
    final live = _live;
    if (live == null) return const SizedBox(height: 96);
    return ValueListenableBuilder(
      valueListenable: live.others,
      builder: (context, others, _) => Column(
        children: [
          Text(
            'Here now',
            style: GoogleFonts.breeSerif(fontSize: 17, color: context.colors.ink),
          ),
          const SizedBox(height: 10),
          if (others.isEmpty)
            Text(
              'Just you so far. Tell your club to hop on!',
              textAlign: TextAlign.center,
              style: GoogleFonts.figtree(fontSize: 13, color: context.colors.inkSoft),
            )
          else ...[
            Wrap(
              spacing: 8,
              runSpacing: 8,
              alignment: WrapAlignment.center,
              children: [
                for (final m in others.take(10))
                  PopIn(
                    key: ValueKey(m.id),
                    child: RingedAvatar(m, size: 46, ring: context.colors.blush),
                  ),
              ],
            ),
            const SizedBox(height: 8),
            Text(
              _names([for (final m in others) m.name]),
              textAlign: TextAlign.center,
              style: GoogleFonts.figtree(fontSize: 13, color: context.colors.inkSoft),
            ),
          ],
        ],
      ),
    );
  }

  static String _names(List<String> names) {
    if (names.length == 1) return '${names.first} is here with you';
    if (names.length <= 3) {
      return '${names.sublist(0, names.length - 1).join(', ')} and ${names.last}';
    }
    return '${names.take(3).join(', ')} + ${names.length - 3} more';
  }

  Widget _voters(YearEndRound r) => GestureDetector(
    behavior: HitTestBehavior.opaque,
    onTap: () => _showVoters(r),
    child: Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Row(
        children: [
          if (r.votedCount > 0) ...[
            AvatarPile(
              r.members.where((m) => m.voted).toList(),
              size: 32,
              max: 4,
            ),
            const SizedBox(width: 10),
          ],
          Expanded(
            child: Text(
              '${r.votedCount} of ${r.members.length} voted',
              style: GoogleFonts.breeSerif(fontSize: 16, color: context.colors.ink),
            ),
          ),
          Text(
            'See all',
            style: GoogleFonts.figtree(fontSize: 13, color: context.colors.accentDeep),
          ),
          Icon(Icons.chevron_right_rounded, size: 18, color: context.colors.accentDeep),
        ],
      ),
    ),
  );

  Widget _countdownCard(
    YearEndRound r,
    String label,
    DateTime until, {
    bool startRecap = false,
  }) => Container(
    width: double.infinity,
    padding: const EdgeInsets.symmetric(vertical: 18, horizontal: 12),
    decoration: BoxDecoration(
      color: context.colors.cream,
      borderRadius: BorderRadius.circular(14),
      border: Border.all(color: context.colors.pinkTintBorder),
    ),
    child: Column(
      children: [
        Text(
          label.toUpperCase(),
          style: GoogleFonts.figtree(fontSize: 13, color: context.colors.accentDeep),
        ),
        const SizedBox(height: 4),
        Countdown(
          round: r,
          until: until,
          onDone: () => _load(startRecap: startRecap),
          builder: (_, left) => Text(
            left,
            textAlign: TextAlign.center,
            style: GoogleFonts.breeSerif(fontSize: 24, color: context.colors.ink),
          ),
        ),
        const SizedBox(height: 4),
        Text(
          yearEndWhen(until),
          style: GoogleFonts.figtree(fontSize: 13, color: context.colors.inkSoft),
        ),
      ],
    ),
  );

  Widget _setupLink(YearEndRound r) => r.isAdmin
      ? YearEndLink('Questions and schedule', onTap: _setup)
      : const SizedBox(height: 8);

  /// The usual order: picture, heading, then the rest, one after another.
  Widget _page(
    YearEndRound r, {
    required YearEndHeading heading,
    required List<Widget> children,
    List<Widget> bottom = const [],
  }) => YearEndScaffold(
    title: switch (r.phase) {
      YearEndPhase.soon ||
      YearEndPhase.open ||
      YearEndPhase.voted => 'Year-end voting',
      _ => 'Results premiere',
    },
    bottom: bottom,
    overlay: _justVoted ? const Confetti() : null,
    child: Column(
      children: [
        _hero(r),
        const SizedBox(height: 22),
        FadeSlideIn(delayMs: 120, child: heading),
        for (final (i, w) in children.indexed) ...[
          const SizedBox(height: 22),
          FadeSlideIn(delayMs: 220 + i * 100, child: w),
        ],
      ],
    ),
  );

  Widget _message(
    String eyebrow,
    String title,
    String text, {
    List<Widget> bottom = const [],
    IconData icon = Icons.menu_book_rounded,
  }) => YearEndScaffold(
    bottom: bottom,
    child: Padding(
      padding: const EdgeInsets.only(top: 70),
      child: Column(
        children: [
          Icon(icon, size: 72, color: context.colors.blush),
          const SizedBox(height: 22),
          YearEndHeading(eyebrow, title, text),
        ],
      ),
    ),
  );

  @override
  Widget build(BuildContext context) {
    final r = _round;
    if (_loading) {
      return YearEndScaffold(
        child: Padding(
          padding: EdgeInsets.only(top: 220),
          child: Center(child: CircularProgressIndicator(color: context.colors.accent)),
        ),
      );
    }
    if (_failed && r == null) {
      return _message(
        'Offline',
        'No connection',
        'Reconnect to see your club\'s year.',
        icon: Icons.wifi_off_rounded,
        bottom: [
          GradientButton(
            label: 'Try again',
            onPressed: () {
              setState(() => _loading = true);
              _load();
            },
          ),
        ],
      );
    }
    if (r == null) {
      return _message(
        'See you in December',
        'Nothing to vote on yet',
        'Year-end voting opens every December.',
      );
    }
    if (r.closed) {
      return _message(
        'Closed',
        'Only admins see this',
        'Voting and the recap are hidden from the other members. Open them '
            'again whenever you like.',
        icon: Icons.lock_outline_rounded,
        bottom: [_setupLink(r)],
      );
    }
    if (r.books.isEmpty) {
      return _message(
        'No eligible books',
        'No finished books yet',
        'A year-end ballot needs at least one book your club finished this year.',
        bottom: [_setupLink(r)],
      );
    }

    switch (r.phase) {
      case YearEndPhase.soon:
        return _page(
          r,
          heading: YearEndHeading(
            '${r.clubName}  /  ${r.year}',
            'Voting opens soon',
            'Think about the books that defined your year.',
          ),
          children: [
            _countdownCard(r, 'Voting opens in', r.opensAt),
            _hereNow(),
          ],
          bottom: [_setupLink(r)],
        );

      case YearEndPhase.open:
        final n = r.questions.length;
        return _page(
          r,
          heading: YearEndHeading(
            'The year in books',
            'Vote with your club',
            '${n == 1 ? 'One question' : '$n questions'}. One book per answer.\n'
                'Make your picks before ${yearEndWhen(r.closesAt)}.',
          ),
          children: [_voters(r), _hereNow()],
          bottom: [
            GradientButton(label: 'Start voting', onPressed: _vote),
            _setupLink(r),
          ],
        );

      case YearEndPhase.voted:
        return _page(
          r,
          heading: const YearEndHeading(
            'Ballot submitted',
            'Your vote is in!',
            'Thanks for making this reading year special.',
          ),
          children: [
            _voters(r),
            _countdownCard(
              r,
              'Results premiere',
              r.premiereAt,
              startRecap: true,
            ),
            _hereNow(),
          ],
          bottom: [_setupLink(r)],
        );

      case YearEndPhase.counting:
        return _page(
          r,
          heading: YearEndHeading(
            'Voting is closed',
            'The premiere is next',
            r.submitted
                ? 'Stay here and it starts for everyone at once.'
                : 'The ballot is locked. Stay here to see what your club picked.',
          ),
          children: [
            _countdownCard(r, 'Starts in', r.premiereAt, startRecap: true),
            _hereNow(),
            _voters(r),
          ],
          bottom: [_setupLink(r)],
        );

      case YearEndPhase.live:
      case YearEndPhase.replay:
        final live = r.phase == YearEndPhase.live;
        return _page(
          r,
          heading: YearEndHeading(
            live ? 'Live now' : '${r.year} replay',
            live ? 'The results are in' : 'Our year in books',
            live
                ? '${r.clubName} is revealing the year together.'
                : 'Relive the reveal, one page at a time.',
          ),
          children: [if (live) _hereNow(), _voters(r)],
          bottom: [
            GradientButton(
              label: _place > 0
                  ? 'Continue the recap'
                  : live
                  ? 'Join live'
                  : 'Watch the recap',
              enabled: r.recap != null,
              onPressed: _watch,
            ),
            if (_place > 0 && r.recap != null)
              YearEndLink(
                'Start from the beginning',
                onTap: () => _watch(again: true),
              ),
            _setupLink(r),
          ],
        );
    }
  }
}

class _VotersSheet extends StatelessWidget {
  final YearEndRound round;
  const _VotersSheet(this.round);

  @override
  Widget build(BuildContext context) => ConstrainedBox(
    constraints: BoxConstraints(
      maxHeight: MediaQuery.sizeOf(context).height * 0.75,
    ),
    child: ListView(
      shrinkWrap: true,
      padding: const EdgeInsets.fromLTRB(24, 0, 24, 30),
      children: [
        Text(
          '${round.votedCount} of ${round.members.length} voted',
          style: GoogleFonts.breeSerif(fontSize: 26, color: context.colors.ink),
        ),
        const SizedBox(height: 6),
        Text(
          'Votes are private. This list only shows who submitted.',
          style: GoogleFonts.figtree(fontSize: 14, color: context.colors.inkSoft),
        ),
        const SizedBox(height: 14),
        for (final m in round.members)
          Container(
            padding: const EdgeInsets.symmetric(vertical: 12),
            decoration: BoxDecoration(
              border: Border(bottom: BorderSide(color: context.colors.fieldBorder)),
            ),
            child: Row(
              children: [
                RingedAvatar(m, size: 36),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    m.name,
                    style: GoogleFonts.breeSerif(fontSize: 14, color: context.colors.ink),
                  ),
                ),
                Text(
                  m.voted ? 'Voted' : 'Not yet',
                  style: GoogleFonts.figtree(
                    fontSize: 13,
                    color: m.voted ? context.colors.accentDeep : context.colors.textHint,
                  ),
                ),
              ],
            ),
          ),
      ],
    ),
  );
}
