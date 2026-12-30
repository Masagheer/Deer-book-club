import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import 'package:deer_bookclub_app/services/safety_service.dart';
import 'package:deer_bookclub_app/widgets/avatars/user_avatar.dart';
import 'package:deer_bookclub_app/widgets/headers/go_back_header_tab.dart';
import 'package:deer_bookclub_app/widgets/layout/screen_fit.dart';
import 'package:deer_bookclub_app/widgets/theme/app_colors.dart';

class BlockedPeoplePage extends StatefulWidget {
  const BlockedPeoplePage({super.key});

  @override
  State<BlockedPeoplePage> createState() => _BlockedPeoplePageState();
}

class _BlockedPeoplePageState extends State<BlockedPeoplePage> {
  List<BlockedPerson>? _people;
  bool _failed = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() => _failed = false);
    try {
      final people = await SafetyService.loadBlocked();
      if (mounted) setState(() => _people = people);
    } catch (e) {
      debugPrint('BLOCKED PEOPLE ERROR: $e');
      if (mounted) setState(() => _failed = true);
    }
  }

  Future<void> _unblock(BlockedPerson p) async {
    try {
      await SafetyService.unblock(p.id);
      if (mounted) setState(() => _people!.remove(p));
    } catch (e) {
      debugPrint('UNBLOCK ERROR: $e');
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Couldn\'t unblock them. Please try again.')),
      );
    }
  }

  Widget _body() {
    final people = _people;
    if (_failed) {
      return Center(
        child: TextButton(
          onPressed: _load,
          child: Text('Couldn\'t load this. Try again',
              style: GoogleFonts.figtree(color: context.colors.accent)),
        ),
      );
    }
    if (people == null) {
      return Center(
          child: CircularProgressIndicator(color: context.colors.accent));
    }
    if (people.isEmpty) {
      return Center(
        child: Text('You haven\'t blocked anyone.',
            style: GoogleFonts.figtree(fontSize: 15, color: context.colors.textHint)),
      );
    }
    // no SafeArea, so the list can scroll behind the header
    final safe = MediaQuery.paddingOf(context);
    return ListView(
      padding: EdgeInsets.fromLTRB(safe.left + 24, headerTop(context) + 60,
          safe.right + 24, safe.bottom + 24),
      children: [
        for (final p in people)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 8),
            child: Row(
              children: [
                UserAvatar(avatarUrl: p.avatarUrl, size: 44),
                const SizedBox(width: 12),
                Expanded(
                  child: Text('@${p.username}',
                      overflow: TextOverflow.ellipsis,
                      style: GoogleFonts.breeSerif(fontSize: 15)),
                ),
                TextButton(
                  onPressed: () => _unblock(p),
                  child: Text('Unblock',
                      style: GoogleFonts.figtree(
                          color: context.colors.accent, fontWeight: FontWeight.w600)),
                ),
              ],
            ),
          ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: context.colors.page,
      body: Stack(
        children: [
          Positioned.fill(child: _body()),
          GoBackHeaderTab(
            pageName: 'Blocked People',
            goBackLabel: 'Go Back',
            onPressed: () => Navigator.pop(context),
          ),
        ],
      ),
    );
  }
}
