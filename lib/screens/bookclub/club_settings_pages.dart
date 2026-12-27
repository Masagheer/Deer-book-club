import 'package:flutter/material.dart';
import 'package:deer_bookclub_app/models/club_draft.dart';
import 'package:deer_bookclub_app/models/interest_catalog.dart';
import 'package:deer_bookclub_app/services/bookclub_service.dart';
import 'package:deer_bookclub_app/services/network_guard.dart';
import 'package:deer_bookclub_app/widgets/animations/reveal.dart';
import 'package:deer_bookclub_app/widgets/bookclub/add_members_panel.dart';
import 'package:deer_bookclub_app/widgets/bookclub/club_access_editor.dart';
import 'package:deer_bookclub_app/widgets/bookclub/club_discovery_editor.dart';
import 'package:deer_bookclub_app/widgets/bookclub/club_list_status.dart';
import 'package:deer_bookclub_app/widgets/bookclub/share_link_card.dart';
import 'package:deer_bookclub_app/widgets/layout/step_page.dart';

// The bookclub settings pages that share their content with onboarding:
//   ShareLinkPage, AddMembersPage, PrivacySettingsPage

/// Loads the club row, then builds the page with it.
class _ClubLoader extends StatefulWidget {
  final String clubId;
  final String title;
  final String subtitle;
  final Widget Function(Map<String, dynamic> club) builder;
  const _ClubLoader({
    required this.clubId,
    required this.title,
    required this.subtitle,
    required this.builder,
  });

  @override
  State<_ClubLoader> createState() => _ClubLoaderState();
}

class _ClubLoaderState extends State<_ClubLoader> {
  Map<String, dynamic>? _club;
  bool _failed = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() => _failed = false);
    try {
      final club = await BookclubService.loadPrivacy(widget.clubId);
      if (mounted) setState(() => _club = club);
    } catch (e) {
      debugPrint('CLUB SETTINGS LOAD ERROR: $e');
      if (mounted) setState(() => _failed = true);
    }
  }

  @override
  Widget build(BuildContext context) {
    final club = _club;
    if (club != null) return widget.builder(club);
    return StepPage(
      key: const ValueKey('loading'),
      title: widget.title,
      subtitle: widget.subtitle,
      children: [
        _failed
            ? ClubListStatus(
                title: 'Couldn\'t load this',
                body: 'Check your connection and try again.',
                actionLabel: 'Try again',
                onAction: _load,
              )
            : const ClubListStatus(loading: true),
      ],
    );
  }
}

ClubAccess _accessOf(Map<String, dynamic> c) => ClubAccess(
      isPrivate: c['is_private'] == true,
      approvalRequired: c['approval_required'] != false,
    );

class ShareLinkPage extends StatelessWidget {
  final String clubId;
  const ShareLinkPage({super.key, required this.clubId});

  static const _title = 'Share your invitation';
  static const _subtitle =
      'Send it to your group chat, your friends or your followers.';

  @override
  Widget build(BuildContext context) => _ClubLoader(
        clubId: clubId,
        title: _title,
        subtitle: _subtitle,
        builder: (club) => StepPage(
          title: _title,
          subtitle: _subtitle,
          children: [
            ShareLinkCard(
              clubId: clubId,
              name: (club['name'] as String?) ?? '',
              tagline: ((club['bio'] as String?) ?? '').trim(),
              imageUrl: club['image_url'] as String?,
              access: _accessOf(club),
            ),
          ],
        ),
      );
}

class AddMembersPage extends StatelessWidget {
  final String clubId;
  const AddMembersPage({super.key, required this.clubId});

  @override
  Widget build(BuildContext context) => StepPage(
        title: 'Add members',
        subtitle: AddMembersPanel.explanation,
        children: [AddMembersPanel(clubId: clubId)],
      );
}

class PrivacySettingsPage extends StatelessWidget {
  final String clubId;
  const PrivacySettingsPage({super.key, required this.clubId});

  static const _title = 'Privacy and discovery';
  static const _subtitle = 'Choose who can find your bookclub and how they join.';

  @override
  Widget build(BuildContext context) => _ClubLoader(
        clubId: clubId,
        title: _title,
        subtitle: _subtitle,
        builder: (club) => _PrivacyForm(clubId: clubId, club: club),
      );
}

class _PrivacyForm extends StatefulWidget {
  final String clubId;
  final Map<String, dynamic> club;
  const _PrivacyForm({required this.clubId, required this.club});

  @override
  State<_PrivacyForm> createState() => _PrivacyFormState();
}

class _PrivacyFormState extends State<_PrivacyForm> {
  late ClubAccess _access = _accessOf(widget.club);
  late String? _language = widget.club['language'] as String?;
  late String? _country = widget.club['country'] as String?;
  late final _interests = InterestSelection(
      List<String>.from((widget.club['interests'] as List?) ?? const []));
  bool _busy = false;

  @override
  void dispose() {
    _interests.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (_busy) return;
    setState(() => _busy = true);
    try {
      if (!await NetworkGuard.ensureOnline(context) || !mounted) return;
      if (!_access.isPrivate) {
        await BookclubService.saveDiscovery(widget.clubId,
            language: _language, country: _country, interests: _interests.value);
      }
      await BookclubService.saveAccess(widget.clubId, _access);
      if (!mounted) return;
      showNote(context, 'Saved.');
      Navigator.of(context).pop();
    } catch (e) {
      debugPrint('SAVE PRIVACY ERROR: $e');
      if (mounted) showNote(context, 'Couldn\'t save that. Please try again.');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) => StepPage(
        title: PrivacySettingsPage._title,
        subtitle: PrivacySettingsPage._subtitle,
        buttonLabel: 'Save',
        busy: _busy,
        onButton: _save,
        children: [
          ClubAccessEditor(
            value: _access,
            onChanged: (v) => setState(() => _access = v),
          ),
          Reveal(
            show: !_access.isPrivate,
            child: Padding(
              padding: const EdgeInsets.only(top: 28),
              child: ClubDiscoveryEditor(
                language: _language,
                country: _country,
                interests: _interests,
                onLanguage: (v) => setState(() => _language = v),
                onCountry: (v) => setState(() => _country = v),
              ),
            ),
          ),
        ],
      );
}
