import 'package:flutter/material.dart';
import 'package:deer_bookclub_app/models/club_draft.dart';
import 'package:deer_bookclub_app/models/interest_catalog.dart';
import 'package:deer_bookclub_app/services/bookclub_service.dart';
import 'package:deer_bookclub_app/services/network_guard.dart';
import 'package:deer_bookclub_app/widgets/bookclub/club_discovery_editor.dart';
import 'package:deer_bookclub_app/widgets/layout/step_page.dart';
import 'create_club_flow.dart';

/// Create a bookclub, step 4 (public clubs only): language, location, interests.
class ClubDiscoveryPage extends StatefulWidget {
  final ClubDraft draft;
  const ClubDiscoveryPage({super.key, required this.draft});

  @override
  State<ClubDiscoveryPage> createState() => _ClubDiscoveryPageState();
}

class _ClubDiscoveryPageState extends State<ClubDiscoveryPage> {
  late final InterestSelection _interests = InterestSelection(widget.draft.interests)
    ..addListener(() => widget.draft.interests = _interests.value);
  bool _busy = false;

  @override
  void dispose() {
    _interests.dispose();
    super.dispose();
  }

  Future<void> _continue() async {
    if (_busy) return;
    setState(() => _busy = true);
    try {
      if (!await NetworkGuard.ensureOnline(context) || !mounted) return;
      final d = widget.draft;
      await BookclubService.saveDiscovery(d.id!,
          language: d.language, country: d.country, interests: d.interests);
      if (!mounted) return;
      openNextClubStep(context, d, ClubStep.discovery);
    } catch (e) {
      debugPrint('CLUB DISCOVERY ERROR: $e');
      if (mounted) showNote(context, 'Couldn\'t save that. Please try again.');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final d = widget.draft;
    return StepPage(
      eyebrow: 'Find your people',
      title: 'Help readers find you',
      subtitle:
          'Tell us a little about your bookclub, so the right readers can discover it.',
      step: d.number(ClubStep.discovery),
      total: d.total,
      buttonLabel: 'Continue',
      busy: _busy,
      onButton: _continue,
      onSkip: () => openNextClubStep(context, d, ClubStep.discovery),
      children: [
        ClubDiscoveryEditor(
          language: d.language,
          country: d.country,
          interests: _interests,
          onLanguage: (v) => setState(() => d.language = v ?? 'en'),
          onCountry: (v) => setState(() => d.country = v),
        ),
      ],
    );
  }
}
