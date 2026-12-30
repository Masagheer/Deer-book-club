import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';

import 'package:deer_bookclub_app/screens/Auth/auth_page.dart';
import 'package:deer_bookclub_app/screens/homepage.dart';
import 'package:deer_bookclub_app/services/account_switcher.dart';
import 'package:deer_bookclub_app/services/network_guard.dart';
import 'package:deer_bookclub_app/widgets/animations/staggered_entrance.dart';
import 'package:deer_bookclub_app/widgets/avatars/user_avatar.dart';
import 'package:deer_bookclub_app/widgets/theme/brand_colors.dart';
import 'package:deer_bookclub_app/widgets/theme/app_colors.dart';


Route<void> _fadeTo(Widget page) => PageRouteBuilder<void>(
      transitionDuration: const Duration(milliseconds: 350),
      pageBuilder: (_, __, ___) => page,
      transitionsBuilder: (_, animation, __, child) =>
          FadeTransition(opacity: animation, child: child),
    );

/// The "Switch Profile" bottom sheet.
Future<void> showAccountSwitcher(BuildContext context) {
  final switcher = AccountSwitcher.instance;
  unawaited(switcher.syncCurrentProfile());
  unawaited(switcher.refreshUnread(force: true));

  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    barrierColor: Colors.black.withValues(alpha: 0.4),
    constraints: const BoxConstraints(maxWidth: 520),
    builder: (_) => const _SwitchSheet(),
  );
}

/// Log out of the active account, then fall back to another saved one.
Future<void> logOutAndContinue(BuildContext context) async {
  final navigator = Navigator.of(context, rootNavigator: true);
  final switcher = AccountSwitcher.instance;
  await switcher.signOutCurrent();

  for (final account in List.of(switcher.accounts.value)) {
    if (await switcher.switchTo(account.id) == SwitchResult.ok) {
      navigator.pushAndRemoveUntil(_fadeTo(HomePage()), (_) => false);
      return;
    }
  }
  navigator.pushAndRemoveUntil(_fadeTo(AuthPage()), (_) => false);
}

class _SwitchSheet extends StatefulWidget {
  const _SwitchSheet();

  @override
  State<_SwitchSheet> createState() => _SwitchSheetState();
}

class _SwitchSheetState extends State<_SwitchSheet>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 700),
  )..forward();

  final _switcher = AccountSwitcher.instance;
  late String? _selectedId = _switcher.currentId;
  bool _busy = false;
  String? _error;

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  Future<void> _select(SavedAccount account) async {
    if (_busy) return;
    if (account.id == _switcher.currentId) {
      Navigator.pop(context);
      return;
    }
    if (account.needsLogin) {
      _addAccount();
      return;
    }

    final online = await NetworkGuard.ensureOnline(
      context,
      message: 'You\'re not connected to the internet.',
    );
    if (!online || !mounted) return;

    HapticFeedback.selectionClick();
    final navigator = Navigator.of(context, rootNavigator: true);
    setState(() {
      _busy = true;
      _error = null;
      _selectedId = account.id;
    });

    final result = await _switcher.switchTo(account.id);
    if (result == SwitchResult.ok) {
      await Future.delayed(const Duration(milliseconds: 250));
      // clears every screen that still shows the old account's data
      navigator.pushAndRemoveUntil(_fadeTo(HomePage()), (_) => false);
      return;
    }
    if (!mounted) return;
    setState(() {
      _busy = false;
      _selectedId = _switcher.currentId;
      _error = result == SwitchResult.needsLogin
          ? 'Please log in to @${account.username} again.'
          : 'Could not switch. Try again.';
    });
  }

  void _addAccount() {
    final navigator = Navigator.of(context);
    navigator.pop();
    navigator.push(MaterialPageRoute(
        builder: (_) => const AuthPage(addingAccount: true)));
  }

  /// Removes a saved profile from this phone. The account itself is kept.
  Future<void> _remove(SavedAccount account) async {
    HapticFeedback.mediumImpact();
    // a logged-out profile has nothing to lose, so don't ask
    if (!account.needsLogin) {
      final sure = await showDialog<bool>(
        context: context,
        builder: (dialog) => AlertDialog(
          backgroundColor: context.colors.sheet,
          title: Text('Remove @${account.username}?',
              style: GoogleFonts.breeSerif(fontSize: 20, color: context.colors.ink)),
          content: Text(
              'This only removes the profile from this phone. The account '
              'is not deleted, and you can log in to it again.',
              style: GoogleFonts.figtree(fontSize: 14, color: context.colors.inkSoft)),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialog, false),
              child: Text('Cancel', style: GoogleFonts.figtree(color: context.colors.inkSoft)),
            ),
            TextButton(
              onPressed: () => Navigator.pop(dialog, true),
              child: Text('Remove',
                  style: GoogleFonts.figtree(
                      fontWeight: FontWeight.w600, color: context.colors.accent)),
            ),
          ],
        ),
      );
      if (sure != true) return;
    }
    await _switcher.forget(account.id);
  }

  Widget _entrance(int i, Widget child) {
    final start = (0.08 * i).clamp(0.0, 0.5).toDouble();
    return StaggeredEntrance(
        parent: _c, start: start, end: start + 0.5, child: child);
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: !_busy,
      child: Container(
        decoration: BoxDecoration(
          color: context.colors.sheet,
          borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
        ),
        child: SafeArea(
          left: false,
          right: false,
          top: false,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(22, 10, 22, 12),
            child: ListenableBuilder(
              listenable:
                  Listenable.merge([_switcher.accounts, _switcher.unread]),
              builder: (context, _) => _content(context),
            ),
          ),
        ),
      ),
    );
  }

  Widget _content(BuildContext context) {
    final list = _switcher.accounts.value;
    final counts = _switcher.unread.value;

    return AnimatedSize(
      duration: const Duration(milliseconds: 240),
      curve: Curves.easeOutCubic,
      alignment: Alignment.topCenter,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Center(
            child: Container(
              width: 40,
              height: 4,
              decoration: BoxDecoration(
                color: context.colors.handle,
                borderRadius: BorderRadius.circular(2),
              ),
            ),
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: Text('Switch Profile',
                    style: GoogleFonts.breeSerif(fontSize: 24, color: context.colors.ink)),
              ),
              IconButton(
                onPressed: _busy ? null : () => Navigator.pop(context),
                icon: Icon(Icons.close_rounded, size: 22, color: context.colors.inkSoft),
              ),
            ],
          ),
          if (list.length > 4)
            Text('${list.length} profiles',
                style: GoogleFonts.figtree(fontSize: 13, color: context.colors.inkSoft)),
          if (_error != null)
            Padding(
              padding: const EdgeInsets.only(top: 6),
              child: Text(_error!,
                  style: GoogleFonts.figtree(
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                      color: context.colors.error)),
            ),
          const SizedBox(height: 8),
          ConstrainedBox(
            constraints: BoxConstraints(
              maxHeight: (MediaQuery.sizeOf(context).height * 0.45)
                  .clamp(120.0, 270.0)
                  .toDouble(),
            ),
            child: ListView.builder(
              shrinkWrap: true,
              padding: EdgeInsets.zero,
              itemCount: list.length,
              itemBuilder: (_, i) => _entrance(
                i,
                _row(list[i], counts[list[i].id] ?? 0),
              ),
            ),
          ),
          Divider(color: kBrandPink.withValues(alpha: 0.18)),
          _entrance(
            list.length,
            InkWell(
              borderRadius: BorderRadius.circular(16),
              onTap: _busy ? null : _addAccount,
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 8),
                child: Row(
                  children: [
                    Container(
                      width: 46,
                      height: 46,
                      decoration: BoxDecoration(
                          color: context.colors.blushSoft, shape: BoxShape.circle),
                      child: Icon(Icons.add_rounded, color: context.colors.ink),
                    ),
                    const SizedBox(width: 14),
                    Text('Add Account',
                        style: GoogleFonts.figtree(
                            fontSize: 15,
                            fontWeight: FontWeight.w600,
                            color: context.colors.ink)),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _row(SavedAccount account, int count) {
    final active = account.id == _switcher.currentId;
    final selected = account.id == _selectedId;

    return InkWell(
      borderRadius: BorderRadius.circular(16),
      onTap: () => _select(account),
      // hold any profile except the active one to remove it from this phone
      onLongPress: active || _busy ? null : () => _remove(account),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 9),
        child: Row(
          children: [
            UserAvatar(avatarUrl: account.avatarUrl, size: 46),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Flexible(
                        child: Text(account.username,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: GoogleFonts.figtree(
                                fontSize: 15,
                                fontWeight: FontWeight.w600,
                                color: context.colors.ink)),
                      ),
                      if (active) ...[
                        const SizedBox(width: 8),
                        Text('Active',
                            style: GoogleFonts.figtree(
                                fontSize: 12, color: context.colors.accent)),
                      ],
                    ],
                  ),
                  Text(
                    account.needsLogin
                        ? 'Log in again · hold to remove'
                        : active
                            ? '@${account.username}'
                            : '@${account.username} · hold to remove',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: GoogleFonts.figtree(fontSize: 12, color: context.colors.inkSoft),
                  ),
                  if (count > 0)
                    Row(
                      children: [
                        Icon(Icons.circle, size: 7, color: context.colors.accent),
                        const SizedBox(width: 5),
                        Text(
                          '$count new notification${count == 1 ? '' : 's'}',
                          style: GoogleFonts.figtree(
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                              color: context.colors.accent),
                        ),
                      ],
                    ),
                ],
              ),
            ),
            AnimatedContainer(
              duration: const Duration(milliseconds: 220),
              width: 26,
              height: 26,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: selected ? kBrandPink : context.colors.field,
                border: Border.all(color: context.colors.accent, width: 1.4),
              ),
              child: selected && _busy
                  ? const Padding(
                      padding: EdgeInsets.all(5),
                      child: CircularProgressIndicator(
                          strokeWidth: 2, color: Colors.white),
                    )
                  : AnimatedScale(
                      scale: selected ? 1 : 0,
                      duration: const Duration(milliseconds: 260),
                      curve: Curves.easeOutBack,
                      child: const Icon(Icons.check_rounded,
                          size: 17, color: Colors.white),
                    ),
            ),
          ],
        ),
      ),
    );
  }
}