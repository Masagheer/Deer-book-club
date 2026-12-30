import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:deer_bookclub_app/models/club_draft.dart';
import 'package:deer_bookclub_app/services/bookclub_service.dart';
import 'package:deer_bookclub_app/services/network_guard.dart';
import 'package:deer_bookclub_app/widgets/Fields/field_label.dart';
import 'package:deer_bookclub_app/widgets/Fields/search_bar.dart';
import 'package:deer_bookclub_app/widgets/avatars/user_avatar.dart';
import 'package:deer_bookclub_app/widgets/cards/club_result_card.dart';
import 'package:deer_bookclub_app/widgets/layout/step_page.dart' show showNote;
import 'package:deer_bookclub_app/widgets/theme/app_colors.dart';

/// Search people by username as you type and add them with one tap.
class AddMembersPanel extends StatefulWidget {
  final String clubId;
  const AddMembersPanel({super.key, required this.clubId});

  static const explanation =
      'Search by username and add them straight away. They get a notification, and they can always choose to leave.';

  @override
  State<AddMembersPanel> createState() => _AddMembersPanelState();
}

class _AddMembersPanelState extends State<AddMembersPanel> {
  String _query = '';
  List<ReaderResult>? _people; // null = first load
  bool _failed = false;
  int _run = 0; // drops answers to older searches
  final _adding = <String>{};

  @override
  void initState() {
    super.initState();
    _search('');
  }

  Future<void> _search(String q) async {
    final run = ++_run;
    setState(() => _query = q.trim());
    try {
      final people = await BookclubService.searchReaders(widget.clubId, _query);
      if (!mounted || run != _run) return;
      setState(() {
        _people = people;
        _failed = false;
      });
    } catch (e) {
      debugPrint('SEARCH READERS ERROR: $e');
      if (!mounted || run != _run) return;
      setState(() {
        _people = [];
        _failed = true;
      });
    }
  }

  Future<void> _add(ReaderResult p) async {
    if (_adding.contains(p.id)) return;
    setState(() => _adding.add(p.id));
    try {
      if (!await NetworkGuard.ensureOnline(context) || !mounted) return;
      final result = await BookclubService.addMember(widget.clubId, p.id);
      if (!mounted) return;
      final state = switch (result) {
        'added' || 'already_member' => 'member',
        'invited' || 'already_invited' => 'invited',
        _ => null,
      };
      if (state == null) {
        showNote(context, 'Couldn\'t add ${p.username}.');
        return;
      }
      if (result == 'invited') {
        showNote(context,
            '${p.username} was in this bookclub before, so we sent an invitation instead.');
      }
      setState(() {
        final i = _people?.indexWhere((x) => x.id == p.id) ?? -1;
        if (i >= 0) _people![i] = p.withState(state);
      });
    } catch (e) {
      debugPrint('ADD MEMBER ERROR: $e');
      if (mounted) {
        showNote(context, 'Couldn\'t add ${p.username}. Please try again.');
      }
    } finally {
      if (mounted) setState(() => _adding.remove(p.id));
    }
  }

  Widget _row(ReaderResult p) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 8),
        child: Row(
          children: [
            UserAvatar(avatarUrl: p.avatarUrl, size: 44),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(p.username,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: GoogleFonts.breeSerif(fontSize: 16)),
                  if (p.shared > 0)
                    Text(
                      '${p.shared} ${p.shared == 1 ? 'interest' : 'interests'} in common',
                      style:
                          GoogleFonts.figtree(fontSize: 12.5, color: context.colors.textHint),
                    ),
                ],
              ),
            ),
            const SizedBox(width: 10),
            MiniGradientButton(
              label: switch (p.state) {
                'member' => 'Member',
                'invited' => 'Invited',
                _ => 'Add',
              },
              muted: p.state != 'none',
              loading: _adding.contains(p.id),
              width: 92,
              onTap: p.state == 'none' ? () => _add(p) : null,
            ),
          ],
        ),
      );

  Widget _message(String text) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 36, horizontal: 12),
        child: Center(
          child: Text(text,
              textAlign: TextAlign.center,
              style: GoogleFonts.figtree(
                  fontSize: 14.5, height: 1.4, color: context.colors.textHint)),
        ),
      );

  @override
  Widget build(BuildContext context) {
    final people = _people;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        CustomBookclubSearchBar(
            placeholder: 'Search by username', onSearch: _search),
        const SizedBox(height: 18),
        if (people == null)
          Padding(
            padding: EdgeInsets.all(36),
            child: Center(child: CircularProgressIndicator(color: context.colors.accent)),
          )
        else if (_failed)
          _message('Couldn\'t search right now. Check your connection.')
        else if (people.isEmpty)
          _message(_query.isEmpty
              ? 'Type a username to find someone.'
              : 'Nobody with a username like "$_query".')
        else ...[
          FieldLabel(_query.isEmpty ? 'Suggested readers' : 'Results'),
          const SizedBox(height: 4),
          for (final p in people) _row(p),
        ],
      ],
    );
  }
}
