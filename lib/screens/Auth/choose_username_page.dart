import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'package:deer_bookclub_app/screens/Auth/auth_widgets.dart';
import 'package:deer_bookclub_app/screens/Auth/privacy_policy_sheet.dart';
import 'package:deer_bookclub_app/screens/Onboarding/profile_setup_page.dart';
import 'package:deer_bookclub_app/services/auth_social_service.dart';
import 'package:deer_bookclub_app/services/profile_service.dart';
import 'package:deer_bookclub_app/services/safety_service.dart';
import 'package:deer_bookclub_app/widgets/layout/step_page.dart';
import 'package:deer_bookclub_app/widgets/popups/account_switch_sheet.dart';
import 'package:deer_bookclub_app/widgets/theme/app_colors.dart';

/// Someone new signed in with Google or Apple: they pick a username and agree
/// to the rules, which registering with an email asks on its own page. After
/// this comes the same profile setup.
class ChooseUsernamePage extends StatefulWidget {
  const ChooseUsernamePage({super.key});

  @override
  State<ChooseUsernamePage> createState() => _ChooseUsernamePageState();
}

class _ChooseUsernamePageState extends State<ChooseUsernamePage> {
  SupabaseClient get _db => Supabase.instance.client;

  final _ctrl = TextEditingController();
  final _focus = FocusNode();
  Timer? _debounce;
  int _checkId = 0; // an older answer must not overwrite a newer one

  String? _error;
  bool _available = false;
  bool _busy = false;
  bool _agreed = false;
  List<String> _suggestions = [];

  @override
  void initState() {
    super.initState();
    _suggest();
  }

  @override
  void dispose() {
    _debounce?.cancel();
    _ctrl.dispose();
    _focus.dispose();
    super.dispose();
  }

  /// Free usernames made from their first name. Never from the email address,
  /// which other people shouldn't be able to guess.
  Future<void> _suggest() async {
    final meta = _db.auth.currentUser?.userMetadata;
    final name = '${meta?['full_name'] ?? meta?['name'] ?? ''}'.trim();
    var base = name
        .split(RegExp(r'\s+'))
        .first
        .toLowerCase()
        .replaceAll(RegExp(r'[^a-z0-9]'), '');
    if (base.length < 2) return; // no name, or not in these letters
    if (base.length > 12) base = base.substring(0, 12);
    try {
      final free = await _db.rpc('filter_available_usernames', params: {
        'p_candidates': [
          if (base.length >= 3) base,
          '${base}_reads',
          'the$base',
          '${base}bookworm',
          'bookish_$base',
        ],
      });
      if (!mounted) return;
      setState(() =>
          _suggestions = (free as List).map((e) => '$e').take(4).toList());
    } catch (e) {
      debugPrint('USERNAME SUGGESTIONS: $e'); // nice to have
    }
  }

  void _onChanged(String value) {
    _debounce?.cancel();
    _checkId++;
    final name = value.trim();
    final problem = ProfileService.validateUsername(name);
    setState(() {
      _available = false;
      // "too short" while someone is still typing is only annoying
      _error = name.length < 3 ? null : problem;
    });
    if (problem == null) {
      _debounce = Timer(const Duration(milliseconds: 500), () => _check(name));
    }
  }

  Future<void> _check(String name) async {
    final id = ++_checkId;
    try {
      final free = await _db
              .rpc('is_username_available', params: {'p_username': name}) ==
          true;
      if (!mounted || id != _checkId) return;
      setState(() {
        _available = free;
        _error = free ? null : 'Username already taken';
      });
    } catch (_) {
      // Saving still refuses a taken one.
    }
  }

  void _pick(String name) {
    _ctrl.text = name;
    _onChanged(name);
  }

  Future<void> _continue() async {
    if (_busy) return;
    FocusScope.of(context).unfocus();
    final name = _ctrl.text.trim();
    final problem = ProfileService.validateUsername(name);
    if (problem != null) {
      setState(() => _error = problem);
      return;
    }

    // Nobody can post before they've agreed to the rules.
    if (!_agreed) {
      if (await showPrivacyPolicySheet(context) != true || !mounted) return;
      _agreed = true;
    }

    _debounce?.cancel();
    _checkId++;
    setState(() => _busy = true);
    try {
      await ProfileService.applyUpdates({'username': name});
      await SocialAuthService.finishNewAccount(name);
      if (!mounted) return;
      Navigator.pushAndRemoveUntil(
        context,
        MaterialPageRoute(builder: (_) => const ProfileSetupPage()),
        (route) => false,
      );
    } catch (e) {
      debugPrint('CHOOSE USERNAME ERROR: $e');
      if (!mounted) return;
      setState(() {
        _available = false;
        if (e is PostgrestException && e.code == '23505') {
          _error = 'Username already taken';
        } else if (SafetyService.isBlockedWords(e)) {
          _error = SafetyService.blockedWordsMessage;
        } else {
          _error = 'Couldn\'t save your username. Please try again.';
        }
      });
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  /// Leaves this account, back to the last one or the login page. Signing in
  /// again continues here.
  Future<void> _back() async {
    if (_busy) return;
    setState(() => _busy = true);
    await logOutAndContinue(context);
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _back();
      },
      child: StepPage(
        title: 'Pick a username',
        subtitle: 'This is the name other readers see. '
            'You can change it later in your settings.',
        buttonLabel: 'Continue',
        onButton: _continue,
        busy: _busy,
        onBack: _back,
        children: [
          AuthTextField(
            label: 'Username',
            hint: '@username',
            controller: _ctrl,
            focusNode: _focus,
            textInputAction: TextInputAction.done,
            autofillHints: const [AutofillHints.newUsername],
            errorText: _error,
            success: _error == null && _available,
            onChanged: _onChanged,
            onSubmitted: (_) => _continue(),
            inputFormatters: [
              LengthLimitingTextInputFormatter(32),
              FilteringTextInputFormatter.deny(RegExp(r'\s')),
            ],
          ),
          if (_suggestions.isNotEmpty) ...[
            const SizedBox(height: 18),
            Text(
              'Try one of these',
              style: GoogleFonts.figtree(
                  fontSize: 12.5, color: context.colors.textHint),
            ),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final (i, name) in _suggestions.indexed)
                  SuggestionChip(
                    key: ValueKey(name),
                    label: '@$name',
                    index: i,
                    onTap: () => _pick(name),
                  ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}
