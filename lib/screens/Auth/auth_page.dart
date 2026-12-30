import 'dart:async';
import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'package:deer_bookclub_app/services/code_cooldown.dart';
import 'auth_widgets.dart';
import 'package:deer_bookclub_app/widgets/common/tap_target.dart';
import 'package:deer_bookclub_app/services/safety_service.dart';
import 'package:deer_bookclub_app/services/auth_social_service.dart';
import 'forget_password_page.dart';
import 'privacy_policy_sheet.dart';
import 'verify_email_page.dart';
import '../homepage.dart';

const _kRememberMeKey = 'remember_me';

enum UsernameStatus { idle, checking, available, taken }

class AuthPage extends StatefulWidget {
  const AuthPage({
    super.key,
    this.startOnRegister = false,
    this.addingAccount = false,
  });

  final bool startOnRegister;

  /// True when opened from "Add Account" while someone is already signed in.
  final bool addingAccount;

  /// Call once in main() right after Supabase.initialize().
  /// Supabase persists sessions by default; if the user unticked
  /// "Remember me" last time, we end that session on the next launch.
  static Future<void> applyRememberMePreference() async {
    final prefs = await SharedPreferences.getInstance();
    final remember = prefs.getBool(_kRememberMeKey) ?? true;
    final auth = Supabase.instance.client.auth;
    if (!remember && auth.currentSession != null) {
      await auth.signOut();
    }
  }

  @override
  State<AuthPage> createState() => _AuthPageState();
}

class _AuthPageState extends State<AuthPage>
    with SingleTickerProviderStateMixin {
  static final _emailRe = RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$');
  static final _usernameRe = RegExp(r'^[A-Za-z0-9_.]+$');
  static const _credentialsError = 'Incorrect email or password';

  SupabaseClient get _db => Supabase.instance.client;

  final _usernameCtrl = TextEditingController();
  final _emailCtrl = TextEditingController();
  final _passwordCtrl = TextEditingController();
  final _usernameFocus = FocusNode();
  final _emailFocus = FocusNode();
  final _passwordFocus = FocusNode();

  late bool _isLogin = !widget.startOnRegister;
  bool _loading = false;
  bool _rememberMe = true;
  String? _lastSignUp; // details of the last sign-up that sent a code

  String? _usernameError;
  String? _emailError;
  String? _passwordError;

  UsernameStatus _usernameStatus = UsernameStatus.idle;
  List<String> _suggestions = [];
  Timer? _debounce;
  int _checkId = 0; // invalidates stale availability responses
  final _rand = Random();

  // One controller drives the whole entrance animation.
  late final AnimationController _intro = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1100),
  );


  // ───────────────────────── lifecycle ─────────────────────────

  @override
  void initState() {
    super.initState();
    _loadRememberPref();

    // Start after the route transition has begun so the entrance is visible.
    Future.delayed(const Duration(milliseconds: 150), () {
      if (mounted) _intro.forward();
    });

    // Existing session → straight to the homepage (same as old LoginPage)
    if (!widget.addingAccount && _db.auth.currentSession != null) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        Navigator.pushAndRemoveUntil(
          context,
          MaterialPageRoute(builder: (context) => const HomePage()),
          (route) => false,
        );
      });
    }
  }

  @override
  void dispose() {
    _debounce?.cancel();
    _intro.dispose();
    _usernameCtrl.dispose();
    _emailCtrl.dispose();
    _passwordCtrl.dispose();
    _usernameFocus.dispose();
    _emailFocus.dispose();
    _passwordFocus.dispose();
    super.dispose();
  }

  Future<void> _loadRememberPref() async {
    final prefs = await SharedPreferences.getInstance();
    if (!mounted) return;
    setState(() => _rememberMe = prefs.getBool(_kRememberMeKey) ?? true);
  }

  Future<void> _saveRememberPref() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_kRememberMeKey, _rememberMe);
  }

  // ───────────────────────── helpers ─────────────────────────

  void _snack(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context)
      ..clearSnackBars()
      ..showSnackBar(SnackBar(content: Text(message)));
  }

  bool _isNetworkError(Object e) {
    final s = e.toString();
    return e is AuthRetryableFetchException ||
        s.contains('SocketException') ||
        s.contains('ClientException') ||
        s.contains('Failed host lookup');
  }

  static const _networkMsg = 'Network error. Check your connection and try again.';

  void _setMode(bool login) {
    if (_isLogin == login) return;
    _debounce?.cancel();
    _checkId++;
    setState(() {
      _isLogin = login;
      _usernameError = null;
      _emailError = null;
      _passwordError = null;
      _usernameStatus = UsernameStatus.idle;
      _suggestions = [];
    });
    if (!login && _usernameCtrl.text.trim().length >= 3) {
      _onUsernameChanged(_usernameCtrl.text);
    }
  }

  // ───────────────────────── validation ─────────────────────────

  String? _usernameValidation(String raw) {
    final u = raw.trim();
    if (u.isEmpty) return 'Username must not be empty';
    if (u.length < 3) return 'Username must be at least 3 characters';
    if (u.length > 20) return 'Username must be 20 characters or less';
    if (!_usernameRe.hasMatch(u)) {
      return 'Use only letters, numbers, "." and "_"';
    }
    return null;
  }

  String? _emailValidation(String raw) {
    final e = raw.trim();
    if (e.isEmpty) return 'Email must not be empty';
    if (!_emailRe.hasMatch(e)) return 'Enter a valid email address';
    return null;
  }

  String? _newPasswordValidation(String pw) {
    if (pw.length < 6) return 'Password must be at least 6 characters';
    if (pw.length > 72) return 'Password must be 72 characters or less';
    return null;
  }

  bool _validateLogin() {
    setState(() {
      _emailError = _emailValidation(_emailCtrl.text);
      _passwordError =
          _passwordCtrl.text.isEmpty ? 'Enter your password' : null;
    });
    return _emailError == null && _passwordError == null;
  }

  bool _validateRegister() {
    setState(() {
      _usernameError = _usernameValidation(_usernameCtrl.text);
      _emailError = _emailValidation(_emailCtrl.text);
      _passwordError = _newPasswordValidation(_passwordCtrl.text);
    });
    return _usernameError == null &&
        _emailError == null &&
        _passwordError == null &&
        _usernameStatus != UsernameStatus.taken;
  }

  void _onEmailChanged(String _) {
    if (_emailError == null && _passwordError != _credentialsError) return;
    setState(() {
      _emailError = null;
      if (_passwordError == _credentialsError) _passwordError = null;
    });
  }

  void _onPasswordChanged(String _) {
    if (_passwordError == null && _emailError != '') return;
    setState(() {
      _passwordError = null;
      if (_emailError == '') _emailError = null; // red border without message
    });
  }

  // ───────────────────────── username availability ─────────────────────────

  void _onUsernameChanged(String value) {
    _debounce?.cancel();
    _checkId++; // anything in flight is now stale
    final u = value.trim();

    String? localError;
    if (u.length > 20 || (u.isNotEmpty && !_usernameRe.hasMatch(u))) {
      localError = _usernameValidation(u);
    }

    setState(() {
      _suggestions = [];
      _usernameError = localError;
      _usernameStatus = (u.length >= 3 && localError == null)
          ? UsernameStatus.checking
          : UsernameStatus.idle;
    });

    if (u.length < 3 || localError != null) return;
    _debounce = Timer(const Duration(milliseconds: 500), () {
      if (mounted) _checkUsername(u);
    });
  }

  /// true = available, false = taken, null = stale or lookup failed.
  Future<bool?> _checkUsername(String username) async {
    final id = ++_checkId;
    if (mounted) setState(() => _usernameStatus = UsernameStatus.checking);

    try {
      final res = await _db
          .rpc('is_username_available', params: {'p_username': username});
      if (!mounted || id != _checkId) return null;

      final available = res == true;
      setState(() {
        _usernameStatus =
            available ? UsernameStatus.available : UsernameStatus.taken;
        _usernameError = null;
        if (available) _suggestions = [];
      });
      if (!available) _loadSuggestions(username, id);
      return available;
    } catch (_) {
      if (!mounted || id != _checkId) return null;
      // Lookup failed: stay quiet, the DB constraint still protects us.
      setState(() => _usernameStatus = UsernameStatus.idle);
      return null;
    }
  }

  List<String> _buildCandidates(String u) {
    final trailing = RegExp(r'(\d+)$').firstMatch(u);
    final stripped = u.replaceAll(RegExp(r'\d+$'), '');
    final base = stripped.isEmpty ? u : stripped;

    final raw = <String>[];
    if (trailing != null) {
      final n = int.tryParse(trailing.group(1)!);
      if (n != null) {
        raw.add('$base${n + 1}');
        raw.add('$base${n + 2}');
      }
    }
    raw.addAll([
      'the$base',
      '${base}_reads',
      '${base}reads',
      '${base}_${1 + _rand.nextInt(99)}',
      '$base${10 + _rand.nextInt(90)}',
      '${base}bookworm',
      'bookish_$base',
      '$base.reads',
    ]);

    final lower = u.toLowerCase();
    final seen = <String>{};
    return raw.where((c) {
      final l = c.toLowerCase();
      return c.length >= 3 &&
          c.length <= 20 &&
          _usernameRe.hasMatch(c) &&
          l != lower &&
          seen.add(l);
    }).toList();
  }

  Future<void> _loadSuggestions(String username, int id) async {
    final candidates = _buildCandidates(username);
    if (candidates.isEmpty) return;
    try {
      // The database tells us which of these are REALLY free.
      final res = await _db.rpc('filter_available_usernames',
          params: {'p_candidates': candidates});
      if (!mounted || id != _checkId) return;
      final free = (res as List).map((e) => e.toString()).take(4).toList();
      setState(() => _suggestions = free);
    } catch (_) {
      // Suggestions are optional; ignore failures.
    }
  }

  void _pickSuggestion(String s) {
    _debounce?.cancel();
    _usernameCtrl.value = TextEditingValue(
      text: s,
      selection: TextSelection.collapsed(offset: s.length),
    );
    setState(() {
      _suggestions = [];
      _usernameError = null;
    });
    _checkUsername(s);
  }

  // ───────────────────────── submit ─────────────────────────

  Future<void> _submit() => _isLogin ? _login() : _register();

  Future<void> _login() async {
    if (_loading) return;
    FocusScope.of(context).unfocus();
    if (!_validateLogin()) return;

    setState(() => _loading = true);
    final email = _emailCtrl.text.trim();

    try {
      final response = await _db.auth.signInWithPassword(
        email: email,
        password: _passwordCtrl.text,
      );
      if (response.session == null || !mounted) return;

      await _saveRememberPref();
      TextInput.finishAutofillContext(); // lets the OS offer to save the login
      if (!mounted) return;

      Navigator.pushAndRemoveUntil(
        context,
        MaterialPageRoute(builder: (context) => const HomePage()),
        (route) => false,
      );
    } on AuthException catch (e) {
      if (!mounted) return;
      if (e is AuthRetryableFetchException) {
        _snack(_networkMsg);
        return;
      }
      final msg = e.message.toLowerCase();

      if (msg.contains('not confirmed')) {
        // Signed up but never verified: send a fresh code and continue there
        try {
          await CodeCooldown.send(
            OtpType.signup,
            email,
            () => _db.auth.resend(type: OtpType.signup, email: email),
          );
        } catch (_) {}
        if (!mounted) return;
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (context) =>
                VerifyEmailPage(email: email, type: OtpType.signup),
          ),
        );
      } else if (msg.contains('invalid login')) {
        setState(() {
          _emailError = ''; // red border, message shown under password
          _passwordError = _credentialsError;
        });
      } else {
        _snack(e.message);
      }
    } catch (e) {
      _snack(_isNetworkError(e) ? _networkMsg : 'Something went wrong.');
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  void _openVerifyEmail(String email) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) =>
            VerifyEmailPage(email: email, type: OtpType.signup),
      ),
    );
  }

  Future<void> _register() async {
    if (_loading) return;
    FocusScope.of(context).unfocus();
    if (!_validateRegister()) return;

    // Nobody can post before they've agreed to the rules.
    if (!_agreedToTerms) {
      if (await showPrivacyPolicySheet(context) != true || !mounted) return;
      _agreedToTerms = true;
    }

    setState(() => _loading = true);
    final username = _usernameCtrl.text.trim();
    final email = _emailCtrl.text.trim();

    try {
      // Registering again also emails a code, so it keeps to the same wait.
      final details = '$username\n$email\n${_passwordCtrl.text}';
      final wait = await CodeCooldown.remaining(OtpType.signup, email);
      if (!mounted) return;
      if (wait > Duration.zero) {
        if (details == _lastSignUp) {
          _openVerifyEmail(email); // went back without changing anything
        } else {
          _snack('We just sent a code to this email. '
              'Try again in ${(wait.inMilliseconds / 1000).ceil()} seconds.');
        }
        return;
      }

      // Re-check right before signing up (the UI result may be old).
      final available = await _checkUsername(username);
      if (!mounted) return;
      if (available == false) return; // _checkUsername already shows "taken"

      final response = await _db.auth.signUp(
        email: email,
        password: _passwordCtrl.text,
        data: {'username': username, ...SafetyService.termsAccepted},
      );

      // Already-registered emails come back with no identities and no code sent.
      final user = response.user;
      if (user != null && (user.identities?.isEmpty ?? false)) {
        if (mounted) {
          setState(() => _emailError = 'This email is already registered');
        }
        return;
      }

      await CodeCooldown.start(OtpType.signup, email);
      _lastSignUp = details;

      TextInput.finishAutofillContext();
      if (!mounted) return;
      _openVerifyEmail(email);
    } on AuthException catch (e) {
      await CodeCooldown.noteRefusal(OtpType.signup, email, e);
      if (!mounted) return;
      if (e is AuthRetryableFetchException) {
        _snack(_networkMsg);
        return;
      }
      final msg = e.message.toLowerCase();

      if (msg.contains('already registered') ||
          msg.contains('already exists') ||
          e.code == 'user_already_exists') {
        setState(() => _emailError = 'This email is already registered');
      } else if (msg.contains('database error')) {
        // Most likely the unique-username index fired (someone took it
        // between our check and the insert). Re-check to find out.
        final ok = await _checkUsername(username);
        if (ok != false) _snack('Could not create your account. Try again.');
      } else if (msg.contains('email') &&
          (msg.contains('invalid') || msg.contains('valid'))) {
        setState(() => _emailError = 'Enter a valid email address');
      } else if (msg.contains('password')) {
        setState(() => _passwordError = e.message);
      } else {
        _snack(e.message);
      }
    } catch (e) {
      _snack(_isNetworkError(e) ? _networkMsg : 'Something went wrong.');
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  bool _agreedToTerms = false;

  void _comingSoon(String provider) => _snack('$provider sign-in is coming soon');

  // ───────────────────────── UI pieces ─────────────────────────

  Widget _heading(double titleSize) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          widget.addingAccount
              ? 'Add another\naccount'
              : 'Welcome to\nDeer Bookclub',
          style: GoogleFonts.breeSerif(
            fontSize: titleSize,
            height: 1.18,
            color: Colors.black,
          ),
        ),
        const SizedBox(height: 8),
        Text(
          widget.addingAccount
              ? 'Log in or register. You can switch back anytime.'
              : 'Your next favourite story is better shared.',
          style: GoogleFonts.figtree(
            fontSize: 15,
            color: const Color(0xFF7C7C7C),
          ),
        ),
      ],
    );
  }

  Widget? _usernameFooter() {
    switch (_usernameStatus) {
      case UsernameStatus.checking:
        return Row(
          key: const ValueKey('uname-checking'),
          mainAxisAlignment: MainAxisAlignment.end,
          children: [
            const SizedBox(
              width: 13,
              height: 13,
              child: CircularProgressIndicator(
                strokeWidth: 2,
                color: kBrandPink,
              ),
            ),
            const SizedBox(width: 8),
            Text(
              'Checking...',
              style: GoogleFonts.figtree(fontSize: 12.5, color: kHintGrey),
            ),
          ],
        );
      case UsernameStatus.available:
        return Row(
          key: const ValueKey('uname-available'),
          mainAxisAlignment: MainAxisAlignment.end,
          children: [
            const Icon(Icons.check_rounded, size: 16, color: kSuccessGreen),
            const SizedBox(width: 6),
            Flexible(
              child: Text(
                '@${_usernameCtrl.text.trim()} is available',
                overflow: TextOverflow.ellipsis,
                style: GoogleFonts.figtree(
                    fontSize: 12.5, color: kSuccessGreen),
              ),
            ),
          ],
        );
      default:
        return null;
    }
  }

  Widget _suggestionBlock() {
    final has = _suggestions.isNotEmpty;
    return AnimatedSize(
      duration: const Duration(milliseconds: 250),
      curve: Curves.easeOut,
      alignment: Alignment.topCenter,
      child: AnimatedSwitcher(
        duration: const Duration(milliseconds: 200),
        layoutBuilder: authTopLeftLayout,
        child: !has
            ? const SizedBox(key: ValueKey('no-sugg'), width: double.infinity)
            : SizedBox(
                key: ValueKey(_suggestions.join(',')),
                width: double.infinity,
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(2, 10, 2, 0),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Try one of these',
                        style: GoogleFonts.figtree(
                            fontSize: 12.5, color: kHintGrey),
                      ),
                      const SizedBox(height: 8),
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: [
                          for (var i = 0; i < _suggestions.length; i++)
                            SuggestionChip(
                              key: ValueKey(_suggestions[i]),
                              label: '@${_suggestions[i]}',
                              index: i,
                              onTap: () => _pickSuggestion(_suggestions[i]),
                            ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
      ),
    );
  }

  Widget _orDivider() {
    final line = Expanded(
      child: Container(height: 1, color: const Color(0xFFE6E6E6)),
    );
    return Row(
      children: [
        line,
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12),
          child: Text(
            'or continue with',
            style: GoogleFonts.figtree(fontSize: 12.5, color: kHintGrey),
          ),
        ),
        line,
      ],
    );
  }

  // ───────────────────────── build ─────────────────────────

  Widget _enter(double start, double end, Widget child) =>
      StaggeredEntrance(parent: _intro, start: start, end: end, child: child);

  void _openPrivacy() {
    FocusScope.of(context).unfocus();
    showPrivacyPolicySheet(context);
  }

  @override
  Widget build(BuildContext context) {
    // Read the keyboard here: this context sits ABOVE the Scaffold, so the
    // insets are still intact (the Scaffold strips them for its body).
    final keyboardOpen = MediaQuery.viewInsetsOf(context).bottom > 0;

    final usernameErrorText = _usernameError ??
        (_usernameStatus == UsernameStatus.taken
            ? 'Username already taken'
            : null);

    return Scaffold(
      backgroundColor: Colors.white,
      body: SafeArea(
        child: Stack(
          children: [
            LayoutBuilder(
          builder: (context, c) {
            // ── Responsive sizing ─────────────────────────────────────────
            // c.maxHeight is the usable height (like 100vh minus system bars).
            // 730 is the height where everything fits at full size; shorter
            // screens shrink gaps and controls proportionally, taller screens
            // put the spare room at the top and above the button.
            final h = c.maxHeight;
            final k = (h / 730).clamp(0.74, 1.0).toDouble();
            double g(double v) => v * k;

            final fieldPad = (15 * k).clamp(11.0, 15.0).toDouble();
            final controlH = (50 * k).clamp(44.0, 50.0).toDouble();
            final tabsH = (52 * k).clamp(44.0, 52.0).toDouble();
            final titleSize = (30 * k).clamp(24.0, 30.0).toDouble();
            final topGap = g(24) + ((h - 730).clamp(0.0, 80.0)) * 0.5;

            // Social buttons + terms are hidden while typing or while the
            // username suggestions need the room.
            final showExtras = !keyboardOpen && _suggestions.isEmpty;

            return GestureDetector(
              behavior: HitTestBehavior.translucent,
              onTap: () => FocusScope.of(context).unfocus(),
              child: CustomScrollView(
                // No scrolling at all unless the keyboard / chips need room.
                physics: (keyboardOpen || _suggestions.isNotEmpty)
                    ? const ClampingScrollPhysics()
                    : const NeverScrollableScrollPhysics(),
                keyboardDismissBehavior:
                    ScrollViewKeyboardDismissBehavior.onDrag,
                slivers: [
                  SliverPadding(
                    padding: EdgeInsets.fromLTRB(22, 0, 22, g(36).clamp(26.0, 36.0).toDouble()),
                    sliver: SliverFillRemaining(
                      hasScrollBody: false,
                      child: AutofillGroup(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            SizedBox(height: topGap),

                            _enter(0.00, 0.40, _heading(titleSize)),
                            SizedBox(height: g(26)),

                            _enter(
                              0.12,
                              0.50,
                              AuthTabSelector(
                                isLogin: _isLogin,
                                onChanged: _setMode,
                                height: tabsH,
                              ),
                            ),
                            SizedBox(height: g(18)),

                            // Username (Register only)
                            _enter(
                              0.20,
                              0.58,
                              Reveal(
                                show: !_isLogin,
                                child: Padding(
                                  padding: EdgeInsets.only(bottom: g(14)),
                                  child: Column(
                                    children: [
                                      AuthTextField(
                                        label: 'Username',
                                        hint: '@username',
                                        controller: _usernameCtrl,
                                        focusNode: _usernameFocus,
                                        verticalPadding: fieldPad,
                                        keyboardType: TextInputType.text,
                                        textInputAction:
                                            TextInputAction.next,
                                        autofillHints: const [
                                          AutofillHints.newUsername
                                        ],
                                        errorText: usernameErrorText,
                                        success: usernameErrorText == null &&
                                            _usernameStatus ==
                                                UsernameStatus.available,
                                        footer: _usernameFooter(),
                                        onChanged: _onUsernameChanged,
                                        onSubmitted: (_) =>
                                            _emailFocus.requestFocus(),
                                        inputFormatters: [
                                          LengthLimitingTextInputFormatter(
                                              32),
                                          FilteringTextInputFormatter.deny(
                                              RegExp(r'\s')),
                                        ],
                                      ),
                                      _suggestionBlock(),
                                    ],
                                  ),
                                ),
                              ),
                            ),

                            _enter(
                              0.26,
                              0.64,
                              AuthTextField(
                                label: 'Email',
                                hint: 'Email address',
                                controller: _emailCtrl,
                                focusNode: _emailFocus,
                                verticalPadding: fieldPad,
                                keyboardType: TextInputType.emailAddress,
                                textInputAction: TextInputAction.next,
                                autofillHints: _isLogin
                                    ? const [
                                        AutofillHints.username,
                                        AutofillHints.email
                                      ]
                                    : const [AutofillHints.email],
                                errorText: _emailError,
                                onChanged: _onEmailChanged,
                                onSubmitted: (_) =>
                                    _passwordFocus.requestFocus(),
                              ),
                            ),
                            SizedBox(height: g(14)),

                            _enter(
                              0.34,
                              0.72,
                              AuthTextField(
                                label: 'Password',
                                hint: 'Enter your password',
                                controller: _passwordCtrl,
                                focusNode: _passwordFocus,
                                verticalPadding: fieldPad,
                                isPassword: true,
                                keyboardType: TextInputType.visiblePassword,
                                textInputAction: TextInputAction.done,
                                autofillHints: _isLogin
                                    ? const [AutofillHints.password]
                                    : const [AutofillHints.newPassword],
                                errorText: _passwordError,
                                onChanged: _onPasswordChanged,
                                onSubmitted: (_) => _submit(),
                              ),
                            ),

                            // Remember me + Forgot password (Login only)
                            _enter(
                              0.42,
                              0.80,
                              Reveal(
                                show: _isLogin,
                                child: Row(
                                  mainAxisAlignment:
                                      MainAxisAlignment.spaceBetween,
                                  children: [
                                    AnimatedCheckRow(
                                      value: _rememberMe,
                                      label: 'Remember me',
                                      onChanged: (v) =>
                                          setState(() => _rememberMe = v),
                                    ),
                                    TextButton(
                                      onPressed: () {
                                        Navigator.push(
                                          context,
                                          MaterialPageRoute(
                                            builder: (context) =>
                                                const ForgetPassword(),
                                          ),
                                        );
                                      },
                                      style: TextButton.styleFrom(
                                        minimumSize: const Size(48, 48),
                                        padding: const EdgeInsets.symmetric(
                                            horizontal: 4),
                                        tapTargetSize:
                                            MaterialTapTargetSize.padded,
                                      ),
                                      child: Text(
                                        'Forgot password?',
                                        style: GoogleFonts.figtree(
                                          color: Colors.black,
                                          fontSize: 14,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),

                            const Spacer(),
                            SizedBox(height: g(16)),

                            _enter(
                              0.50,
                              0.88,
                              AnimatedGradientButton(
                                label: _isLogin ? 'Login' : 'Register',
                                loading: _loading,
                                height: controlH,
                                onPressed: _submit,
                              ),
                            ),

                            _enter(
                              0.58,
                              1.00,
                              Reveal(
                                show: showExtras,
                                child: Column(
                                  children: [
                                    if (kGoogleSignInReady ||
                                        kAppleSignInReady) ...[
                                      SizedBox(height: g(18)),
                                      _orDivider(),
                                      SizedBox(height: g(14)),
                                      Row(
                                        children: [
                                          if (kGoogleSignInReady)
                                            Expanded(
                                              child: SocialAuthButton(
                                                icon: const GoogleGMark(),
                                                label: 'Google',
                                                height: controlH,
                                                onPressed: () =>
                                                    _comingSoon('Google'),
                                              ),
                                            ),
                                          if (kGoogleSignInReady &&
                                              kAppleSignInReady)
                                            const SizedBox(width: 12),
                                          if (kAppleSignInReady)
                                            Expanded(
                                              child: SocialAuthButton(
                                                icon: const Icon(Icons.apple,
                                                    size: 24,
                                                    color: Colors.black),
                                                label: 'Apple',
                                                height: controlH,
                                                onPressed: () =>
                                                    _comingSoon('Apple'),
                                              ),
                                            ),
                                        ],
                                      ),
                                    ],
                                    SizedBox(height: g(6)),
                                    // Whole line is a 44px-high tap target.
                                    Center(
                                      child: TapTarget(
                                        minSize: 44,
                                        onTap: _openPrivacy,
                                        child: Text.rich(
                                          TextSpan(
                                            style: GoogleFonts.figtree(
                                              fontSize: 12.5,
                                              color: kHintGrey,
                                            ),
                                            children: [
                                              const TextSpan(
                                                text:
                                                    'By continuing you agree to our Community Rules and ',
                                              ),
                                              TextSpan(
                                                text: 'Privacy Policy',
                                                style: GoogleFonts.figtree(
                                                  fontSize: 12.5,
                                                  fontWeight: FontWeight.w600,
                                                  color: kBrandPink,
                                                  decoration: TextDecoration
                                                      .underline,
                                                  decorationColor: kBrandPink,
                                                ),
                                              ),
                                            ],
                                          ),
                                          textAlign: TextAlign.center,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            );
          },
        ),
            if (widget.addingAccount)
              Positioned(
                top: 4,
                right: 8,
                child: IconButton(
                  tooltip: 'Cancel',
                  onPressed: () => Navigator.maybePop(context),
                  icon: const Icon(Icons.close_rounded, color: kHintGrey),
                ),
              ),
          ],
        ),
      ),
    );
  }
}