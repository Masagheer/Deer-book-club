import 'package:flutter/material.dart';
import 'package:deer_bookclub_app/services/safety_service.dart';
import 'package:deer_bookclub_app/models/club_draft.dart';
import 'package:deer_bookclub_app/services/bookclub_service.dart';
import 'package:deer_bookclub_app/services/network_guard.dart';
import 'package:deer_bookclub_app/widgets/bookclub/rules_editor.dart';
import 'package:deer_bookclub_app/widgets/goodreads/gr_widgets.dart';
import 'package:deer_bookclub_app/widgets/layout/step_page.dart';
import 'package:deer_bookclub_app/widgets/popups/bookclub_popup.dart';
import 'create_club_flow.dart';

/// Create a bookclub: optional house rules, with a preview of the popup.
class ClubRulesPage extends StatefulWidget {
  final ClubDraft draft;
  const ClubRulesPage({super.key, required this.draft});

  @override
  State<ClubRulesPage> createState() => _ClubRulesPageState();
}

class _ClubRulesPageState extends State<ClubRulesPage> {
  bool _busy = false;
  bool _saved = false; // rules were stored before, so clearing them must save too

  Future<void> _continue() async {
    if (_busy) return;
    final d = widget.draft;
    if (d.rules.isEmpty && !_saved) return _next();
    setState(() => _busy = true);
    try {
      if (!await NetworkGuard.ensureOnline(context) || !mounted) return;
      await BookclubService.saveRules(d.id!, d.rules);
      _saved = true;
      if (mounted) _next();
    } catch (e) {
      debugPrint('CLUB RULES ERROR: $e');
      if (mounted) showNote(context, SafetyService.isBlockedWords(e)
            ? SafetyService.blockedWordsMessage
            : 'Couldn\'t save the rules. Please try again.');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  void _next() {
    FocusScope.of(context).unfocus();
    openNextClubStep(context, widget.draft, ClubStep.rules);
  }

  void _preview() {
    FocusScope.of(context).unfocus();
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (_) => BookclubRulesPopup(
        imageUrl: widget.draft.imageUrl,
        rules: widget.draft.rules,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final d = widget.draft;
    return StepPage(
      eyebrow: 'House rules',
      title: 'Any rules for your bookclub?',
      subtitle:
          'New members see them in a popup the first time they open the bookclub. You can add up to ${BookclubService.maxRules}.',
      step: d.number(ClubStep.rules),
      total: d.total,
      buttonLabel: 'Continue',
      busy: _busy,
      onButton: _continue,
      onSkip: _next,
      children: [
        RulesEditor(
          initial: d.rules,
          onChanged: (r) => setState(() => d.rules = r),
        ),
        const SizedBox(height: 12),
        if (d.rules.isNotEmpty)
          TextLink('See what members will see', onTap: _preview),
      ],
    );
  }
}
