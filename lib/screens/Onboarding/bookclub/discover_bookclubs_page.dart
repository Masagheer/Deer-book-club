import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:deer_bookclub_app/models/club_draft.dart';
import 'package:deer_bookclub_app/models/interest_catalog.dart';
import 'package:deer_bookclub_app/services/bookclub_service.dart';
import 'package:deer_bookclub_app/widgets/animations/reveal.dart';
import 'package:deer_bookclub_app/widgets/bookclub/club_list_status.dart';
import 'package:deer_bookclub_app/widgets/buttons/selectable_chip.dart';
import 'package:deer_bookclub_app/widgets/cards/club_result_card.dart';
import 'package:deer_bookclub_app/widgets/layout/step_page.dart';
import 'package:deer_bookclub_app/widgets/transitions/slide_route.dart';
import '../welcome_page.dart';
import 'join_bookclub_page.dart';

enum _Tab {
  forYou('For you', 'for_you'),
  reading('Reading now', 'reading'),
  open('Open to join', 'open'),
  genres('Genres', 'for_you');

  final String label;
  final String filter;
  const _Tab(this.label, this.filter);
}

/// Public bookclubs, best matches with the reader's interests first.
class DiscoverBookclubsPage extends StatefulWidget {
  /// False when opened from the homepage, where there is nothing to skip.
  final bool firstTime;
  const DiscoverBookclubsPage({super.key, this.firstTime = true});

  @override
  State<DiscoverBookclubsPage> createState() => _DiscoverBookclubsPageState();
}

class _DiscoverBookclubsPageState extends State<DiscoverBookclubsPage> {
  _Tab _tab = _Tab.forYou;
  String? _genre;
  List<Interest> _genres = InterestCatalog.popular;

  List<ClubPreview>? _clubs; // null = loading
  bool _failed = false;
  int _run = 0;

  @override
  void initState() {
    super.initState();
    _load();
    _loadMyGenres();
  }

  /// My own interests come first in the Genres tab.
  Future<void> _loadMyGenres() async {
    try {
      final db = Supabase.instance.client;
      final row = await db
          .from('profiles')
          .select('interests')
          .eq('id', db.auth.currentUser!.id)
          .maybeSingle();
      final mine = [
        for (final id in (row?['interests'] as List?) ?? const [])
          if (InterestCatalog.byId[id] != null) InterestCatalog.byId[id]!,
      ];
      if (!mounted) return;
      setState(() => _genres = {...mine, ...InterestCatalog.popular}.toList());
    } catch (e) {
      debugPrint('DISCOVER GENRES ERROR: $e'); // the popular ones still show
    }
  }

  Future<void> _load() async {
    final run = ++_run;
    setState(() {
      _clubs = null;
      _failed = false;
    });
    try {
      final clubs = await BookclubService.find(
        filter: _tab.filter,
        interest: _tab == _Tab.genres ? _genre : null,
      );
      if (!mounted || run != _run) return;
      setState(() => _clubs = clubs);
    } catch (e) {
      debugPrint('DISCOVER ERROR: $e');
      if (!mounted || run != _run) return;
      setState(() {
        _clubs = [];
        _failed = true;
      });
    }
  }

  void _pickTab(_Tab t) {
    if (_tab == t) return;
    setState(() {
      _tab = t;
      if (t == _Tab.genres) _genre ??= _genres.first.id;
    });
    _load();
  }

  Future<void> _open(ClubPreview c) async {
    await Navigator.push(
        context, SlideRoute(page: JoinBookclubPage(initial: c)));
    if (mounted) _load(); // a request may have been sent
  }

  Widget _list() {
    final clubs = _clubs;
    if (clubs == null) return const ClubListStatus(loading: true);
    if (_failed) {
      return ClubListStatus(
        title: 'Couldn\'t load bookclubs',
        body: 'Check your connection and try again.',
        actionLabel: 'Try again',
        onAction: _load,
      );
    }
    if (clubs.isEmpty) {
      return ClubListStatus(
        title: 'Nothing here yet',
        body: switch (_tab) {
          _Tab.genres => 'No public bookclub reads this yet. Try another genre.',
          _Tab.open => 'No bookclub is open to everyone right now.',
          _Tab.reading => 'No public bookclub is reading a book right now.',
          _Tab.forYou =>
            'There are no public bookclubs to join yet. You could start the first one!',
        },
      );
    }
    final top = clubs.length >= 2 ? clubs.take(2).toList() : <ClubPreview>[];
    return Column(
      children: [
        if (top.isNotEmpty)
          Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: Row(
              children: [
                Expanded(
                    child: ClubSpotlightCard(
                        club: top[0], onTap: () => _open(top[0]))),
                const SizedBox(width: 12),
                Expanded(
                    child: ClubSpotlightCard(
                        club: top[1], onTap: () => _open(top[1]))),
              ],
            ),
          ),
        for (final c in clubs.skip(top.length))
          Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: ClubResultCard(club: c, onTap: () => _open(c)),
          ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    return StepPage(
      title: 'Find your people',
      subtitle: 'Bookclubs that read what you love, best matches first.',
      secondaryLabel: widget.firstTime ? 'Skip, I\'ll explore later' : null,
      onSecondary: () => goToHome(context),
      children: [
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            for (final t in _Tab.values)
              SelectableChip(
                label: t.label,
                height: 40,
                horizontalPadding: 12,
                selected: _tab == t,
                onTap: () => _pickTab(t),
              ),
          ],
        ),
        Reveal(
          show: _tab == _Tab.genres,
          child: Padding(
            padding: const EdgeInsets.only(top: 12),
            child: SizedBox(
              height: 38,
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                itemCount: _genres.length,
                separatorBuilder: (_, __) => const SizedBox(width: 8),
                itemBuilder: (_, i) => SelectableChip(
                  label: _genres[i].label,
                  height: 38,
                  horizontalPadding: 14,
                  selected: _genre == _genres[i].id,
                  accent: true,
                  onTap: () {
                    if (_genre == _genres[i].id) return;
                    setState(() => _genre = _genres[i].id);
                    _load();
                  },
                ),
              ),
            ),
          ),
        ),
        const SizedBox(height: 18),
        _list(),
      ],
    );
  }
}
