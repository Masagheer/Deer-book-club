import 'dart:io';
import 'package:deer_bookclub_app/widgets/theme/app_colors.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:deer_bookclub_app/models/club_draft.dart';
import 'package:deer_bookclub_app/models/interest_catalog.dart';
import 'package:deer_bookclub_app/screens/bookclub/completion/add_past_book_page.dart';
import 'package:deer_bookclub_app/screens/bookclub/completion/book_completion_service.dart';
import 'package:deer_bookclub_app/screens/bookclub/completion/past_book_page.dart';
import 'package:deer_bookclub_app/services/bookclub_service.dart';
import 'package:deer_bookclub_app/services/image_cache.dart';
import 'package:deer_bookclub_app/widgets/animations/reveal.dart';
import 'package:deer_bookclub_app/widgets/bookclub/add_members_panel.dart';
import 'package:deer_bookclub_app/widgets/bookclub/club_access_editor.dart';
import 'package:deer_bookclub_app/widgets/bookclub/club_discovery_editor.dart';
import 'package:deer_bookclub_app/widgets/bookclub/club_list_status.dart';
import 'package:deer_bookclub_app/widgets/bookclub/share_link_card.dart';
import 'package:deer_bookclub_app/widgets/bookclub/club_basics_editor.dart';
import 'package:deer_bookclub_app/widgets/bookclub/club_links_editor.dart';
import 'package:deer_bookclub_app/widgets/bookclub/past_books_grid.dart';
import 'package:deer_bookclub_app/widgets/bookclub/rules_editor.dart';
import 'package:deer_bookclub_app/widgets/cards/option_card.dart';
import 'package:deer_bookclub_app/widgets/goodreads/gr_widgets.dart';
import 'package:deer_bookclub_app/widgets/layout/step_page.dart';
import 'package:deer_bookclub_app/widgets/popups/bookclub_popup.dart';
import 'package:deer_bookclub_app/widgets/settings/settings_form_page.dart';

// The bookclub settings pages that share their content with onboarding:
//   ClubProfileSettingsPage, ClubLinksSettingsPage, ClubRulesSettingsPage,
//   ClubPastBooksSettingsPage, PrivacySettingsPage, DiscoverySettingsPage,
//   ShareLinkPage, AddMembersPage

/// Builds the page with [club], or loads the club row first when it is null.
class _ClubLoader extends StatefulWidget {
  final String clubId;
  final Map<String, dynamic>? club;
  final String title;
  final String subtitle;
  final Widget Function(Map<String, dynamic> club) builder;
  const _ClubLoader({
    required this.clubId,
    this.club,
    required this.title,
    required this.subtitle,
    required this.builder,
  });

  @override
  State<_ClubLoader> createState() => _ClubLoaderState();
}

class _ClubLoaderState extends State<_ClubLoader> {
  late Map<String, dynamic>? _club = widget.club;
  bool _failed = false;

  @override
  void initState() {
    super.initState();
    if (_club == null) _load();
  }

  Future<void> _load() async {
    setState(() => _failed = false);
    try {
      final club = await BookclubService.loadSettings(widget.clubId);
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

const _failedToLoad = 'Couldn\'t load this. Check your connection.';

/// Picture, name and tagline.
class ClubProfileSettingsPage extends StatelessWidget {
  final String clubId;
  final Map<String, dynamic>? club;
  const ClubProfileSettingsPage({super.key, required this.clubId, this.club});

  static const _title = 'Your bookclub\'s face';
  static const _subtitle =
      'A picture, a name and a tagline are how people recognize your bookclub.';

  @override
  Widget build(BuildContext context) => _ClubLoader(
        clubId: clubId,
        club: club,
        title: _title,
        subtitle: _subtitle,
        builder: (club) => _ProfileForm(clubId: clubId, club: club),
      );
}

class _ProfileForm extends StatefulWidget {
  final String clubId;
  final Map<String, dynamic> club;
  const _ProfileForm({required this.clubId, required this.club});

  @override
  State<_ProfileForm> createState() => _ProfileFormState();
}

class _ProfileFormState extends State<_ProfileForm> {
  late final String _oldName = ((widget.club['name'] as String?) ?? '').trim();
  late final String _oldTagline = ((widget.club['bio'] as String?) ?? '').trim();
  late final String? _oldImage = widget.club['image_url'] as String?;

  late final _name = TextEditingController(text: _oldName);
  late final _tagline = TextEditingController(text: _oldTagline);
  File? _image;

  @override
  void initState() {
    super.initState();
    _name.addListener(_refresh);
    _tagline.addListener(_refresh);
  }

  void _refresh() => setState(() {});

  @override
  void dispose() {
    _name.dispose();
    _tagline.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    await BookclubService.saveBasics(ClubDraft()
      ..id = widget.clubId
      ..name = _name.text
      ..tagline = _tagline.text
      ..image = _image);
    final old = _oldImage;
    if (_image != null && old != null && old.isNotEmpty) {
      try {
        await evictNetImage(old);
      } catch (e) {
        debugPrint('OLD PICTURE CACHE ERROR: $e'); // it's saved either way
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final error = BookclubService.validateName(_name.text);
    return SettingsFormPage(
      title: ClubProfileSettingsPage._title,
      subtitle: ClubProfileSettingsPage._subtitle,
      changed: _image != null ||
          _name.text.trim() != _oldName ||
          _tagline.text.trim() != _oldTagline,
      valid: error == null,
      onSave: _save,
      children: [
        ClubBasicsEditor(
          imageUrl: _oldImage,
          name: _name,
          tagline: _tagline,
          nameError: error,
          onImage: (image) => setState(() => _image = image),
        ),
      ],
    );
  }
}

/// Where members talk. Links are saved one by one in their popup.
class ClubLinksSettingsPage extends StatefulWidget {
  final String clubId;
  final String clubName;
  const ClubLinksSettingsPage(
      {super.key, required this.clubId, required this.clubName});

  @override
  State<ClubLinksSettingsPage> createState() => _ClubLinksSettingsPageState();
}

class _ClubLinksSettingsPageState extends State<ClubLinksSettingsPage>
    with ClubLinksState {
  @override
  String get linksClubId => widget.clubId;
  @override
  String get linksClubName => widget.clubName;

  @override
  Widget build(BuildContext context) => StepPage(
        title: 'Where your members talk',
        subtitle:
            'There\'s no group chat inside Deer Bookclub, so add the places where your bookclub can chat and stay in touch.',
        buttonLabel: links.isEmpty ? 'Add a link' : 'Add another link',
        onButton: () => openLinkSheet(pick: true),
        children: [
          ClubLinksEditor(
            links: links,
            onEdit: (l) => openLinkSheet(edit: l),
            onAdd: (platform) => openLinkSheet(add: platform),
          ),
        ],
      );
}

class ClubRulesSettingsPage extends StatelessWidget {
  final String clubId;
  final Map<String, dynamic>? club;
  const ClubRulesSettingsPage({super.key, required this.clubId, this.club});

  static const _title = 'House rules';
  static const _subtitle =
      'New members see them the first time they open the bookclub. When you change them, everyone sees them once more.';

  @override
  Widget build(BuildContext context) => _ClubLoader(
        clubId: clubId,
        club: club,
        title: _title,
        subtitle: _subtitle,
        builder: (club) => _RulesForm(clubId: clubId, club: club),
      );
}

class _RulesForm extends StatefulWidget {
  final String clubId;
  final Map<String, dynamic> club;
  const _RulesForm({required this.clubId, required this.club});

  @override
  State<_RulesForm> createState() => _RulesFormState();
}

class _RulesFormState extends State<_RulesForm> {
  late final _oldRules =
      List<String>.from((widget.club['rules'] as List?) ?? const []);
  // a club without rules starts switched on, ready to write the first one
  late final bool _oldOn =
      widget.club['rules_enabled'] == true || _oldRules.isEmpty;

  late List<String> _rules = _oldRules;
  late bool _on = _oldOn;

  void _preview() {
    FocusScope.of(context).unfocus();
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (_) => BookclubRulesPopup(
        imageUrl: widget.club['image_url'] as String?,
        rules: _rules,
      ),
    );
  }

  @override
  Widget build(BuildContext context) => SettingsFormPage(
        title: ClubRulesSettingsPage._title,
        subtitle: ClubRulesSettingsPage._subtitle,
        changed: !listEquals(_rules, _oldRules) ||
            (_on != _oldOn && _rules.isNotEmpty),
        onSave: () =>
            BookclubService.saveRules(widget.clubId, _rules, enabled: _on),
        children: [
          TintCard(
            padding: const EdgeInsets.fromLTRB(16, 6, 8, 6),
            child: Row(
              children: [
                Expanded(
                  child: Text('Show the rules to members',
                      style: GoogleFonts.figtree(
                          fontSize: 15, fontWeight: FontWeight.w600)),
                ),
                Switch(
                  value: _on,
                  activeTrackColor: context.colors.brand,
                  onChanged: (on) => setState(() => _on = on),
                ),
              ],
            ),
          ),
          const SizedBox(height: 18),
          Reveal(
            show: _on,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                RulesEditor(
                  initial: _rules,
                  onChanged: (r) => setState(() => _rules = r),
                ),
                const SizedBox(height: 12),
                if (_rules.isNotEmpty)
                  TextLink('See what members will see', onTap: _preview),
              ],
            ),
          ),
        ],
      );
}

/// The books a club finished: add older ones, or open one to remove it.
class ClubPastBooksSettingsPage extends StatefulWidget {
  final String clubId;
  const ClubPastBooksSettingsPage({super.key, required this.clubId});

  @override
  State<ClubPastBooksSettingsPage> createState() =>
      _ClubPastBooksSettingsPageState();
}

class _ClubPastBooksSettingsPageState extends State<ClubPastBooksSettingsPage> {
  List<PastBook> _books = [];

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      final books = await BookCompletionService.loadPastBooks(widget.clubId);
      if (mounted) setState(() => _books = books);
    } catch (e) {
      debugPrint('CLUB PAST BOOKS ERROR: $e');
      if (mounted) showNote(context, _failedToLoad);
    }
  }

  Future<void> _open(Widget page) async {
    await Navigator.push(context, MaterialPageRoute(builder: (_) => page));
    if (mounted) _load();
  }

  @override
  Widget build(BuildContext context) => StepPage(
        title: 'Past books',
        subtitle:
            'Add books you read together outside the app. Tap a book to see it or remove it.',
        children: [
          PastBooksGrid(
            books: _books,
            onAdd: () => _open(AddPastBookPage(bookclubId: widget.clubId)),
            onOpen: (b) => _open(PastBookPage(past: b, canManage: true)),
          ),
        ],
      );
}

class PrivacySettingsPage extends StatelessWidget {
  final String clubId;
  final Map<String, dynamic>? club;
  const PrivacySettingsPage({super.key, required this.clubId, this.club});

  static const _title = 'Who\'s welcome in your bookclub?';
  static const _subtitle = 'Choose who can find your bookclub and how they join.';

  @override
  Widget build(BuildContext context) => _ClubLoader(
        clubId: clubId,
        club: club,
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
  late final ClubAccess _old = _accessOf(widget.club);
  late ClubAccess _access = _old;

  @override
  Widget build(BuildContext context) => SettingsFormPage(
        title: PrivacySettingsPage._title,
        subtitle: PrivacySettingsPage._subtitle,
        changed: _access != _old,
        onSave: () => BookclubService.saveAccess(widget.clubId, _access),
        children: [
          ClubAccessEditor(
            value: _access,
            onChanged: (v) => setState(() => _access = v),
          ),
        ],
      );
}

/// Language, region and interests. Always editable; a private club's are kept
/// for when it goes public.
class DiscoverySettingsPage extends StatelessWidget {
  final String clubId;
  final Map<String, dynamic>? club;
  const DiscoverySettingsPage({super.key, required this.clubId, this.club});

  static const _title = 'Help readers find you';
  static const _subtitle =
      'Tell us a little about your bookclub, so the right readers can discover it.';

  @override
  Widget build(BuildContext context) => _ClubLoader(
        clubId: clubId,
        club: club,
        title: _title,
        subtitle: _subtitle,
        builder: (club) => _DiscoveryForm(clubId: clubId, club: club),
      );
}

class _DiscoveryForm extends StatefulWidget {
  final String clubId;
  final Map<String, dynamic> club;
  const _DiscoveryForm({required this.clubId, required this.club});

  @override
  State<_DiscoveryForm> createState() => _DiscoveryFormState();
}

class _DiscoveryFormState extends State<_DiscoveryForm> {
  late final _oldInterests =
      Set<String>.from((widget.club['interests'] as List?) ?? const []);

  late String? _language = widget.club['language'] as String?;
  late String? _country = widget.club['country'] as String?;
  late final _interests = InterestSelection(_oldInterests)
    ..addListener(() => setState(() {}));

  @override
  void dispose() {
    _interests.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => SettingsFormPage(
        title: DiscoverySettingsPage._title,
        subtitle: DiscoverySettingsPage._subtitle,
        changed: _language != widget.club['language'] ||
            _country != widget.club['country'] ||
            !_interests.sameAs(_oldInterests),
        onSave: () => BookclubService.saveDiscovery(widget.clubId,
            language: _language,
            country: _country,
            interests: _interests.value),
        children: [
          if (widget.club['is_private'] == true) ...[
            const InfoNote(
              icon: Icons.lock_outline_rounded,
              title: 'Your bookclub is private',
              body:
                  'It stays out of search, so readers only see this if you make it public in Privacy.',
            ),
            const SizedBox(height: 22),
          ],
          ClubDiscoveryEditor(
            language: _language,
            country: _country,
            interests: _interests,
            onLanguage: (v) => setState(() => _language = v),
            onCountry: (v) => setState(() => _country = v),
          ),
        ],
      );
}
