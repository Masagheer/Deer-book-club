import 'package:flutter/material.dart';
import 'package:deer_bookclub_app/models/club_draft.dart';
import 'package:deer_bookclub_app/services/bookclub_service.dart';
import 'package:deer_bookclub_app/services/network_guard.dart';
import 'package:deer_bookclub_app/widgets/bookclub/club_access_editor.dart';
import 'package:deer_bookclub_app/widgets/layout/step_page.dart';
import 'create_club_flow.dart';

/// Create a bookclub, step 3: private or public, and how people get in.
class ClubAccessPage extends StatefulWidget {
  final ClubDraft draft;
  const ClubAccessPage({super.key, required this.draft});

  @override
  State<ClubAccessPage> createState() => _ClubAccessPageState();
}

class _ClubAccessPageState extends State<ClubAccessPage> {
  bool _busy = false;

  Future<void> _continue() async {
    if (_busy) return;
    setState(() => _busy = true);
    try {
      if (!await NetworkGuard.ensureOnline(context) || !mounted) return;
      final d = widget.draft;
      await BookclubService.saveAccess(d.id!, d.access!);
      if (!mounted) return;
      openNextClubStep(context, d, ClubStep.access);
    } catch (e) {
      debugPrint('CLUB ACCESS ERROR: $e');
      if (mounted) showNote(context, 'Couldn\'t save that. Please try again.');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final d = widget.draft;
    return StepPage(
      eyebrow: 'Doors and discovery',
      title: 'Who\'s welcome in your bookclub?',
      subtitle: 'You can change this at any time in the bookclub settings.',
      step: d.number(ClubStep.access),
      total: d.total,
      buttonLabel: 'Continue',
      busy: _busy,
      onButton: d.access == null ? null : _continue,
      children: [
        ClubAccessEditor(
          value: d.access,
          onChanged: (v) => setState(() => d.access = v),
        ),
      ],
    );
  }
}
