import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import 'package:deer_bookclub_app/services/share_passes.dart';
import 'package:deer_bookclub_app/widgets/Fields/field_label.dart';
import 'package:deer_bookclub_app/widgets/Fields/search_bar.dart';
import 'package:deer_bookclub_app/widgets/avatars/user_avatar.dart';
import 'package:deer_bookclub_app/widgets/cards/option_card.dart';
import 'package:deer_bookclub_app/widgets/layout/step_page.dart';
import 'package:deer_bookclub_app/widgets/settings/settings_form_page.dart';
import 'package:deer_bookclub_app/widgets/theme/app_colors.dart';

/// Who may share any document with their bookclubs. Only the people who run
/// the app can open it, and the server checks that again.
class SharePassesPage extends StatefulWidget {
  const SharePassesPage({super.key});

  @override
  State<SharePassesPage> createState() => _SharePassesPageState();
}

class _SharePassesPageState extends State<SharePassesPage> {
  String _query = '';
  List<SharePassPerson>? _people; // null = first load
  bool _failed = false;
  int _run = 0; // drops answers to older searches

  @override
  void initState() {
    super.initState();
    _search('');
  }

  Future<void> _search(String q) async {
    final run = ++_run;
    final query = q.trim();
    List<SharePassPerson> people = [];
    var failed = false;
    try {
      people = await SharePassPerson.find(query);
    } catch (e) {
      debugPrint('SHARE PASSES ERROR: $e');
      failed = true;
    }
    if (!mounted || run != _run) return;
    setState(() {
      _query = query;
      _people = people;
      _failed = failed;
    });
  }

  Future<void> _open(SharePassPerson p) async {
    FocusScope.of(context).unfocus();
    final saved = await Navigator.push<bool>(
      context,
      MaterialPageRoute(builder: (_) => SharePassPage(person: p)),
    );
    if (saved == true && mounted) _search(_query);
  }

  Widget _message(String text) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 36, horizontal: 12),
        child: Center(
          child: Text(text,
              textAlign: TextAlign.center,
              style: GoogleFonts.figtree(
                  fontSize: 14.5, height: 1.4, color: context.colors.textHint)),
        ),
      );

  Widget _row(SharePassPerson p) => InkWell(
        onTap: () => _open(p),
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 10),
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
                    Text(
                      p.pass.line,
                      style: GoogleFonts.figtree(
                          fontSize: 13,
                          color: p.pass.works
                              ? context.colors.accent
                              : context.colors.textHint),
                    ),
                  ],
                ),
              ),
              Icon(Icons.chevron_right_rounded,
                  color: context.colors.textHint, size: 22),
            ],
          ),
        ),
      );

  @override
  Widget build(BuildContext context) {
    final people = _people;
    return StepPage(
      title: 'Share any document',
      subtitle: 'The people you pick can share any document with the bookclubs '
          'they run. Members read it without adding their own copy.',
      children: [
        CustomBookclubSearchBar(
            placeholder: 'Search by username', onSearch: _search),
        const SizedBox(height: 18),
        if (people == null)
          Padding(
            padding: const EdgeInsets.all(36),
            child: Center(
                child: CircularProgressIndicator(color: context.colors.accent)),
          )
        else if (_failed)
          _message('Couldn\'t load this. Check your connection.')
        else if (people.isEmpty)
          _message(_query.isEmpty
              ? 'Nobody yet. Search for someone to turn it on for them.'
              : 'Nobody with a username like "$_query".')
        else ...[
          FieldLabel(_query.isEmpty ? 'People you picked' : 'Results'),
          const SizedBox(height: 4),
          for (final p in people) _row(p),
        ],
      ],
    );
  }
}

enum _Choice { off, on, untilDay }

/// Turns it on or off for one person, with an end date or without.
class SharePassPage extends StatefulWidget {
  final SharePassPerson person;
  const SharePassPage({super.key, required this.person});

  @override
  State<SharePassPage> createState() => _SharePassPageState();
}

class _SharePassPageState extends State<SharePassPage> {
  late final SharePass _before = widget.person.pass;
  late DateTime? _day = _before.works ? _before.lastDay : null;
  late _Choice _choice = !_before.works
      ? _Choice.off
      : _day == null
          ? _Choice.on
          : _Choice.untilDay;
  late final _Choice _choiceBefore = _choice;

  Future<void> _pickDay() async {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final day = await showDatePicker(
      context: context,
      initialDate: _day ?? today.add(const Duration(days: 7)),
      firstDate: today,
      lastDate: DateTime(now.year + 5, now.month, now.day),
      helpText: 'Last day',
    );
    if (day == null || !mounted) return;
    setState(() {
      _day = day;
      _choice = _Choice.untilDay;
    });
  }

  @override
  Widget build(BuildContext context) {
    final p = widget.person;
    final day = _day;
    return SettingsFormPage(
      title: p.username,
      subtitle: 'Can they share any document with the bookclubs they run?',
      changed: _choice != _choiceBefore ||
          (_choice == _Choice.untilDay && day != _before.lastDay),
      onSave: () => p.save(switch (_choice) {
        _Choice.off => SharePass.none,
        _Choice.on => const SharePass(true),
        _Choice.untilDay => SharePass(true, SharePass.endOf(day!)),
      }),
      children: [
        OptionCard(
          leading: const IconTile(icon: Icons.block_rounded),
          title: 'Off',
          subtitle: 'They can only share books that are free to share',
          selected: _choice == _Choice.off,
          onTap: () => setState(() => _choice = _Choice.off),
        ),
        const SizedBox(height: 12),
        OptionCard(
          leading: const IconTile(icon: Icons.all_inclusive_rounded),
          title: 'On',
          subtitle: 'Until you turn it off',
          selected: _choice == _Choice.on,
          onTap: () => setState(() => _choice = _Choice.on),
        ),
        const SizedBox(height: 12),
        OptionCard(
          leading: const IconTile(icon: Icons.event_outlined),
          title: 'On until a date',
          subtitle: day == null
              ? 'It turns off by itself after that day'
              : '${SharePass(true, SharePass.endOf(day)).line}. Tap to change',
          selected: _choice == _Choice.untilDay,
          onTap: _pickDay,
        ),
        const SizedBox(height: 20),
        if (p.runs == 0) ...[
          const InfoNote(
            icon: Icons.groups_outlined,
            title: 'They don\'t run a bookclub yet',
            body: 'Only a bookclub\'s owner and admins can add books, so this '
                'does nothing until they are one.',
          ),
          const SizedBox(height: 12),
        ],
        const InfoNote(
          icon: Icons.info_outline_rounded,
          title: 'When it\'s off again',
          body: 'They can\'t share anything new. What they already shared stays '
              'until the bookclub finishes it.',
        ),
      ],
    );
  }
}
