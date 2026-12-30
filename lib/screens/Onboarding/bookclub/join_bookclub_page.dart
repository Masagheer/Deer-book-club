import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:deer_bookclub_app/models/club_draft.dart';
import 'package:deer_bookclub_app/services/bookclub_service.dart';
import 'package:deer_bookclub_app/services/network_guard.dart';
import 'package:deer_bookclub_app/widgets/Fields/animated_text_area.dart';
import 'package:deer_bookclub_app/widgets/Fields/field_label.dart';
import 'package:deer_bookclub_app/widgets/Fields/search_bar.dart';
import 'package:deer_bookclub_app/widgets/bookclub/club_list_status.dart';
import 'package:deer_bookclub_app/widgets/cards/club_result_card.dart';
import 'package:deer_bookclub_app/widgets/cards/option_card.dart';
import 'package:deer_bookclub_app/widgets/layout/step_page.dart';
import 'package:deer_bookclub_app/widgets/transitions/slide_route.dart';
import '../welcome_page.dart';
import 'club_ready_page.dart';
import 'discover_bookclubs_page.dart';
import 'package:deer_bookclub_app/widgets/theme/app_colors.dart';

/// Find a bookclub by name and join it, or ask to join.
class JoinBookclubPage extends StatefulWidget {
  final ClubPreview? initial; // opened from discovery with a club picked
  const JoinBookclubPage({super.key, this.initial});

  @override
  State<JoinBookclubPage> createState() => _JoinBookclubPageState();
}

class _JoinBookclubPageState extends State<JoinBookclubPage> {
  final _message = TextEditingController();
  final _messageFocus = FocusNode();

  String _query = '';
  List<ClubPreview>? _results;
  bool _loading = false;
  bool _failed = false;
  int _run = 0;

  late ClubPreview? _picked = widget.initial;
  late bool _sent = widget.initial?.isPending ?? false;
  bool _busy = false;

  @override
  void dispose() {
    _message.dispose();
    _messageFocus.dispose();
    super.dispose();
  }

  Future<void> _search(String q) async {
    final run = ++_run;
    _query = q.trim();
    if (_query.isEmpty) {
      setState(() {
        _results = null;
        _loading = false;
        _failed = false;
      });
      return;
    }
    setState(() {
      _loading = _results == null; // keep the old list while typing on
      _failed = false;
    });
    try {
      final found = await BookclubService.find(query: _query);
      if (!mounted || run != _run) return;
      setState(() {
        _results = found;
        _loading = false;
      });
    } catch (e) {
      debugPrint('FIND CLUBS ERROR: $e');
      if (!mounted || run != _run) return;
      setState(() {
        _results = null;
        _loading = false;
        _failed = true;
      });
    }
  }

  void _pick(ClubPreview c) {
    FocusScope.of(context).unfocus();
    setState(() {
      _picked = c;
      _sent = c.isPending;
    });
  }

  void _unpick() {
    if (widget.initial != null) {
      Navigator.pop(context);
      return;
    }
    setState(() => _picked = null);
    if (_query.isNotEmpty) _search(_query); // it may say "Request sent" now
  }

  Future<void> _join() async {
    final club = _picked;
    if (club == null || _busy) return;
    if (club.isMember) return goToClub(context, club.id);
    FocusScope.of(context).unfocus();
    setState(() => _busy = true);
    try {
      if (!await NetworkGuard.ensureOnline(context) || !mounted) return;
      final result =
          await BookclubService.join(club.id, message: _message.text.trim());
      if (!mounted) return;
      switch (result) {
        case 'joined' || 'already_member':
          goToClub(context, club.id);
        case 'pending':
          setState(() => _sent = true);
        default:
          showNote(context, 'This bookclub doesn\'t exist anymore.');
      }
    } catch (e) {
      debugPrint('JOIN ERROR: $e');
      if (mounted) showNote(context, 'Couldn\'t join. Please try again.');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) =>
      _picked == null ? _searchPage() : _clubPage(_picked!);

  Widget _searchPage() {
    final results = _results;
    return StepPage(
      key: const ValueKey('search'),
      title: 'Join a bookclub',
      subtitle:
          'Type the bookclub\'s name. Private bookclubs don\'t show up here, so ask the owner for their link.',
      children: [
        CustomBookclubSearchBar(
            placeholder: 'Search for a bookclub', onSearch: _search),
        const SizedBox(height: 18),
        if (_loading)
          const ClubListStatus(loading: true)
        else if (_failed)
          ClubListStatus(
            title: 'Couldn\'t search',
            body: 'Check your connection and try again.',
            actionLabel: 'Try again',
            onAction: () => _search(_query),
          )
        else if (results == null)
          ClubListStatus(
            title: 'Not sure what it\'s called?',
            body: 'Browse bookclubs that match your taste instead.',
            actionLabel: 'Discover bookclubs',
            onAction: () => Navigator.push(
                context, SlideRoute(page: const DiscoverBookclubsPage())),
          )
        else if (results.isEmpty)
          ClubListStatus(
            title: 'No bookclub called "$_query"',
            body: 'Check the spelling. If it\'s private, ask for the link.',
          )
        else
          for (final c in results)
            Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: ClubResultCard(club: c, onTap: () => _pick(c)),
            ),
      ],
    );
  }

  Widget _clubPage(ClubPreview c) {
    final asks = c.approvalRequired && !c.isMember;
    return PopScope(
      // the phone's back button returns to the results, not to the welcome page
      canPop: widget.initial != null,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop && !_busy) _unpick();
      },
      child: StepPage(
        key: ValueKey('club-${c.id}'),
        title: _sent ? 'Request sent' : c.name,
        subtitle: _sent
            ? 'The owner of ${c.name} will answer soon. We\'ll let you know as soon as you\'re in.'
            : c.bio.isEmpty
                ? 'Is this the one you\'re looking for?'
                : c.bio,
        onBack: _unpick,
        busy: _busy,
        buttonLabel: _sent
            ? 'Take me home'
            : c.isMember
                ? 'Open bookclub'
                : asks
                    ? 'Request to join'
                    : 'Join bookclub',
        onButton: _sent ? () => goToHome(context) : _join,
        secondaryLabel: _sent ? 'Find another bookclub' : null,
        onSecondary: _unpick,
        children: [
          ClubResultCard(club: c, selected: true, onTap: () {}),
          if (asks && !_sent) ...[
            const SizedBox(height: 22),
            const FieldLabel('Say hi to the owner (optional)'),
            const SizedBox(height: 8),
            AnimatedTextArea(
              controller: _message,
              focusNode: _messageFocus,
              hint: 'Hi! I love cozy mysteries and slow reads. Can I join?',
              maxLength: 200,
              height: 110,
            ),
            const SizedBox(height: 8),
            Text('The owner approves new members, so they\'ll see this first.',
                style: GoogleFonts.figtree(fontSize: 13, color: context.colors.textHint)),
          ] else if (_sent) ...[
            const SizedBox(height: 18),
            const InfoNote(
              icon: Icons.notifications_none_rounded,
              title: 'What happens next?',
              body:
                  'You\'ll get a notification when they answer. Until then, you can look around the app or join other bookclubs.',
            ),
          ],
        ],
      ),
    );
  }
}
