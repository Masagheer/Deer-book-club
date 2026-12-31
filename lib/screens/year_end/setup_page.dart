import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import 'package:deer_bookclub_app/models/year_end.dart';
import 'package:deer_bookclub_app/screens/year_end/recap/recap_player.dart';
import 'package:deer_bookclub_app/screens/year_end/recap/sample_recap.dart';
import 'package:deer_bookclub_app/screens/year_end/year_end_scaffold.dart';
import 'package:deer_bookclub_app/services/year_end_service.dart';
import 'package:deer_bookclub_app/widgets/buttons/gradient_button.dart';
import 'package:deer_bookclub_app/widgets/buttons/secondary_button.dart';
import 'package:deer_bookclub_app/widgets/layout/step_page.dart' show showNote;
import 'package:deer_bookclub_app/widgets/popups/bookclub_popup.dart';
import 'package:deer_bookclub_app/widgets/theme/brand_colors.dart';
import 'package:deer_bookclub_app/widgets/theme/app_colors.dart';

/// Opens the setup from the bookclub's settings, which don't have the round.
Future<void> openYearEndSetup(BuildContext context, String clubId) async {
  try {
    var round = await YearEndService.load(clubId);
    if (!context.mounted) return;
    if (round == null) {
      // outside December nothing opens by itself
      if (!await _askToOpen(context)) return;
      await YearEndService.restart(clubId);
      round = await YearEndService.load(clubId);
      if (!context.mounted) return;
    }
    if (round == null || !round.isAdmin) {
      showNote(context, 'Year-end voting starts in December.');
      return;
    }
    final found = round;
    await Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => YearEndSetupPage(round: found)),
    );
  } catch (e) {
    debugPrint('YEAR-END SETUP ERROR: $e');
    if (context.mounted) {
      showNote(context, YearEndService.explain(e));
    }
  }
}

Future<bool> _askToOpen(BuildContext context) async =>
    await showModalBottomSheet<bool>(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (sheet) => BookclubLeavePopup(
        question: 'Open year-end voting for your club now? Everyone gets a '
            'notification if there are finished books to vote on.',
        firstButtonText: 'Open voting',
        secondButtonText: 'Cancel',
        firstButtonOnPressed: () => Navigator.pop(sheet, true),
        secondButtonOnPressed: () => Navigator.pop(sheet, false),
      ),
    ) ??
    false;

/// Owner and admins: which questions are on the ballot, the club's own
/// questions, and when everything happens.
class YearEndSetupPage extends StatefulWidget {
  final YearEndRound round;
  const YearEndSetupPage({super.key, required this.round});

  @override
  State<YearEndSetupPage> createState() => _YearEndSetupPageState();
}

class _YearEndSetupPageState extends State<YearEndSetupPage> {
  static const _max = 10;

  late YearEndRound _round = widget.round;
  late List<YearEndQuestion> _questions = [..._round.allQuestions];
  late DateTime _opens = _round.opensAt;
  late DateTime _closes = _round.closesAt;
  late DateTime _premiere = _round.premiereAt;
  bool _questionsChanged = false;
  bool _busy = false;

  bool get _locked => _round.votedCount > 0;
  int get _on => _questions.where((q) => q.enabled).length;
  bool get _scheduleOk =>
      _opens.isBefore(_closes) && !_premiere.isBefore(_closes);

  Future<void> _run(
    Future<void> Function() job,
    String done, {
    bool leave = false,
  }) async {
    if (_busy) return;
    setState(() => _busy = true);
    try {
      await job();
      final fresh = await YearEndService.load(_round.clubId);
      if (!mounted) return;
      showNote(context, done);
      if (leave || fresh == null) {
        Navigator.pop(context);
        return;
      }
      setState(() {
        _round = fresh;
        _questions = [...fresh.allQuestions];
        _opens = fresh.opensAt;
        _closes = fresh.closesAt;
        _premiere = fresh.premiereAt;
        _questionsChanged = false;
      });
    } catch (e) {
      debugPrint('SAVE YEAR-END SETUP ERROR: $e');
      if (mounted) showNote(context, YearEndService.explain(e));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  void _save() => _run(
    () => YearEndService.saveSetup(
      _round.clubId,
      opens: _opens == _round.opensAt ? null : _opens,
      closes: _closes == _round.closesAt ? null : _closes,
      premiere: _premiere == _round.premiereAt ? null : _premiere,
      questions: _questionsChanged ? _questions : null,
    ),
    'Saved.',
    leave: true,
  );

  /// Keeps the votes that are in. When the closing time is over, voting stays
  /// open for one more day.
  void _openNow() {
    final now = _round.now;
    final over = !_round.closesAt.isAfter(now);
    final closes = now.add(const Duration(days: 1));
    _run(
      () => YearEndService.saveSetup(
        _round.clubId,
        opens: _round.opensAt.isAfter(now) ? now : null,
        closes: over ? closes : null,
        premiere: over ? closes.add(const Duration(hours: 1)) : null,
      ),
      over
          ? 'Voting is open for one more day. Change the times above.'
          : 'Voting is open.',
    );
  }

  void _closeVoting() => _confirm(
    'Close voting for everyone now? The results still premiere ${yearEndWhen(_round.premiereAt)}.',
    'Close voting',
    () => _run(
      () => YearEndService.saveSetup(
        _round.clubId,
        closes: _round.now.subtract(const Duration(seconds: 1)),
      ),
      'Voting is closed.',
    ),
  );

  void _close() => _confirm(
    'Close it and hide it from all members? The votes stay, and you can open it again.',
    'Close and hide',
    () => _run(
      () => YearEndService.close(_round.clubId),
      'Closed. Members don\'t see it anymore.',
    ),
  );

  // a minute, so people can gather on the countdown first
  void _premiereNow() => _confirm(
    'Close voting for everyone and open the recap in 1 minute?',
    'Open the recap',
    () => _run(
      () => YearEndService.saveSetup(
        _round.clubId,
        opens: _round.phase == YearEndPhase.soon
            ? _round.now.subtract(const Duration(minutes: 1))
            : null,
        closes: _round.closesAt.isAfter(_round.now)
            ? _round.now.subtract(const Duration(seconds: 1))
            : null,
        premiere: _round.now.add(const Duration(minutes: 1)),
      ),
      'The recap opens in 1 minute.',
      leave: true,
    ),
  );

  void _restart() => _confirm(
    'Delete all ${_round.votedCount} ballots and start voting again? This can\'t be undone.',
    'Delete and restart',
    () => _run(
      () => YearEndService.restart(_round.clubId),
      'Voting is open again.',
    ),
  );

  void _confirm(String question, String yes, VoidCallback onYes) =>
      showModalBottomSheet(
        context: context,
        backgroundColor: Colors.transparent,
        isScrollControlled: true,
        builder: (sheet) => BookclubLeavePopup(
          question: question,
          firstButtonText: yes,
          secondButtonText: 'Cancel',
          firstButtonOnPressed: () {
            Navigator.pop(sheet);
            onYes();
          },
          secondButtonOnPressed: () => Navigator.pop(sheet),
        ),
      );

  // ───────────── questions ─────────────

  void _toggle(int i, bool on) {
    if (on && _on >= _max) {
      showNote(context, 'A ballot has at most $_max questions.');
      return;
    }
    if (!on && _on == 1) {
      showNote(context, 'A ballot needs at least one question.');
      return;
    }
    setState(() {
      _questions[i] = _questions[i].withEnabled(on);
      _questionsChanged = true;
    });
  }

  void _move(int from, int to) => setState(() {
    _questions.insert(to > from ? to - 1 : to, _questions.removeAt(from));
    _questionsChanged = true;
  });

  Future<void> _addQuestion() async {
    if (_on >= _max) {
      showNote(context, 'Turn one off first. A ballot has at most $_max.');
      return;
    }
    final title = await showDialog<String>(
      context: context,
      builder: (_) => const _AddQuestionDialog(),
    );
    if (title == null || !mounted) return;
    setState(() {
      // after the last one that is on
      final at = _questions.lastIndexWhere((q) => q.enabled) + 1;
      _questions.insert(at, YearEndQuestion(title: title));
      _questionsChanged = true;
    });
  }

  Widget _question(int i) {
    final q = _questions[i];
    return Container(
      key: ObjectKey(q),
      decoration: BoxDecoration(
        color: context.colors.page,
        border: Border(bottom: BorderSide(color: context.colors.fieldBorder)),
      ),
      child: Row(
        children: [
          ReorderableDragStartListener(
            index: i,
            enabled: !_locked,
            child: Padding(
              padding: EdgeInsets.fromLTRB(0, 14, 12, 14),
              child: Icon(
                Icons.drag_indicator_rounded,
                size: 18,
                color: context.colors.textHint,
              ),
            ),
          ),
          Expanded(
            child: Text(
              q.title,
              style: GoogleFonts.figtree(
                fontSize: 15,
                fontWeight: FontWeight.w600,
                color: q.enabled ? context.colors.ink : context.colors.textHint,
              ),
            ),
          ),
          if (q.custom && !_locked)
            IconButton(
              tooltip: 'Remove ${q.title}',
              icon: Icon(Icons.close_rounded, size: 18, color: context.colors.textHint),
              onPressed: () {
                if (q.enabled && _on == 1) {
                  showNote(context, 'A ballot needs at least one question.');
                  return;
                }
                setState(() {
                  _questions.removeAt(i);
                  _questionsChanged = true;
                });
              },
            ),
          Switch(
            value: q.enabled,
            activeTrackColor: kBrandPink,
            onChanged: _locked ? null : (on) => _toggle(i, on),
          ),
        ],
      ),
    );
  }

  // ───────────── schedule ─────────────

  Future<void> _pickTime(DateTime at, ValueChanged<DateTime> set) async {
    final y = _round.year;
    final day = await showDatePicker(
      context: context,
      initialDate: at,
      firstDate: DateTime(y, 12, 1),
      lastDate: _round.anytime
          ? _round.now.add(const Duration(days: 364))
          : DateTime(y + 1, 1, 31),
    );
    if (day == null || !mounted) return;
    final time = await showTimePicker(
      context: context,
      initialTime: TimeOfDay.fromDateTime(at),
    );
    if (time == null || !mounted) return;
    setState(
      () => set(DateTime(day.year, day.month, day.day, time.hour, time.minute)),
    );
  }

  Widget _time(String label, DateTime at, ValueChanged<DateTime> set) =>
      GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: () => _pickTime(at, set),
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 12),
          decoration: BoxDecoration(
            border: Border(bottom: BorderSide(color: context.colors.fieldBorder)),
          ),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      label,
                      style: GoogleFonts.figtree(
                        fontSize: 15,
                        fontWeight: FontWeight.w600,
                        color: context.colors.ink,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      yearEndWhen(at),
                      style: GoogleFonts.figtree(fontSize: 13, color: context.colors.inkSoft),
                    ),
                  ],
                ),
              ),
              Icon(Icons.chevron_right_rounded, color: context.colors.accentDeep),
            ],
          ),
        ),
      );

  Widget _title(String text, [String? note]) => Padding(
    padding: const EdgeInsets.only(top: 26, bottom: 6),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(text, style: GoogleFonts.breeSerif(fontSize: 20, color: context.colors.ink)),
        if (note != null)
          Text(note, style: GoogleFonts.figtree(fontSize: 13, color: context.colors.inkSoft)),
      ],
    ),
  );

  @override
  Widget build(BuildContext context) {
    final phase = _round.phase;
    final voting =
        !_round.closed &&
        (phase == YearEndPhase.open || phase == YearEndPhase.voted);
    final shown =
        !_round.closed &&
        (phase == YearEndPhase.live || phase == YearEndPhase.replay);
    final actions = [
      if (!voting && (!shown || _round.anytime))
        ('Open voting now', _openNow),
      if (voting) ('Close voting now', _closeVoting),
      if (!shown && _round.books.isNotEmpty)
        ('Open the recap in 1 minute', _premiereNow),
      if (!_round.closed && phase != YearEndPhase.soon)
        (shown ? 'Close the recap' : 'Close and hide from members', _close),
      if (phase != YearEndPhase.soon) ('Restart voting', _restart),
    ];
    return YearEndScaffold(
      title: 'Year-end setup',
      bottom: [
        GradientButton(
          label: 'Save setup',
          loading: _busy,
          enabled: _scheduleOk,
          onPressed: _save,
        ),
      ],
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Question setup',
            style: GoogleFonts.breeSerif(fontSize: 28, color: context.colors.ink),
          ),
          Text(
            _locked
                ? 'Voting has started, so the questions are locked.'
                : 'Up to $_max questions. Every answer is a book. $_on on now.',
            style: GoogleFonts.figtree(fontSize: 13, color: context.colors.inkSoft),
          ),
          const SizedBox(height: 10),
          ReorderableListView.builder(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            buildDefaultDragHandles: false,
            itemCount: _questions.length,
            onReorder: _move,
            itemBuilder: (_, i) => _question(i),
          ),
          if (!_locked)
            Center(
              child: YearEndLink('Add your own question', onTap: _addQuestion),
            ),
          _title('Schedule', 'In your local time.'),
          _time('Voting opens', _opens, (t) => _opens = t),
          _time('Voting closes', _closes, (t) => _closes = t),
          _time('Results premiere', _premiere, (t) => _premiere = t),
          if (!_scheduleOk)
            Padding(
              padding: const EdgeInsets.only(top: 8),
              child: Text(
                'Voting has to open, then close, and the premiere comes last.',
                style: GoogleFonts.figtree(fontSize: 13, color: context.colors.error),
              ),
            ),
          _title(
            'Right now',
            _round.closed ? 'Closed. Only admins see it.' : null,
          ),
          for (final (label, onTap) in actions)
            Padding(
              padding: const EdgeInsets.only(top: 10),
              child: SecondaryButton(label: label, onPressed: onTap),
            ),
          if (kDebugMode) ...[
            const SizedBox(height: 10),
            SecondaryButton(
              label: 'Preview the recap with sample books',
              onPressed: () => Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) =>
                      RecapPlayer(round: sampleRound(_round), live: false),
                ),
              ),
            ),
            const SizedBox(height: 6),
            Text(
              'The preview is only in test builds, not in the store app.',
              style: GoogleFonts.figtree(fontSize: 12, color: context.colors.textHint),
            ),
          ],
        ],
      ),
    );
  }
}

class _AddQuestionDialog extends StatefulWidget {
  const _AddQuestionDialog();

  @override
  State<_AddQuestionDialog> createState() => _AddQuestionDialogState();
}

class _AddQuestionDialogState extends State<_AddQuestionDialog> {
  final _text = TextEditingController();

  @override
  void dispose() {
    _text.dispose();
    super.dispose();
  }

  void _add() {
    final t = _text.text.trim();
    if (t.isNotEmpty) Navigator.pop(context, t);
  }

  @override
  Widget build(BuildContext context) => Dialog(
    backgroundColor: context.colors.sheet,
    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
    child: SingleChildScrollView(
      padding: const EdgeInsets.all(22),
      child: Column(
        children: [
          const YearEndHeading(
            'Custom question',
            'Add your own question',
            'Give the club another way to look back.',
          ),
          const SizedBox(height: 16),
          TextField(
            controller: _text,
            autofocus: true,
            maxLength: 80,
            textCapitalization: TextCapitalization.sentences,
            onChanged: (_) => setState(() {}),
            onSubmitted: (_) => _add(),
            style: GoogleFonts.figtree(fontSize: 15, color: context.colors.ink),
            decoration: InputDecoration(
              hintText: 'Saddest book ever',
              hintStyle: GoogleFonts.figtree(color: context.colors.textHint),
              filled: true,
              fillColor: context.colors.paleFill,
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(10),
                borderSide: BorderSide(color: context.colors.fieldBorder),
              ),
              focusedBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(10),
                borderSide: BorderSide(color: context.colors.accent),
              ),
            ),
          ),
          const SizedBox(height: 6),
          GradientButton(
            label: 'Add question',
            enabled: _text.text.trim().isNotEmpty,
            onPressed: _add,
          ),
          YearEndLink('Cancel', onTap: () => Navigator.pop(context)),
        ],
      ),
    ),
  );
}
