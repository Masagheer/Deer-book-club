import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'interests_page.dart';
import '../Auth/auth_page.dart';
import 'package:deer_bookclub_app/services/safety_service.dart';
import 'package:deer_bookclub_app/services/network_guard.dart';
import 'package:deer_bookclub_app/services/profile_service.dart';
import 'package:deer_bookclub_app/widgets/Fields/animated_text_area.dart';
import 'package:deer_bookclub_app/widgets/Fields/field_label.dart';
import 'package:deer_bookclub_app/widgets/animations/reveal.dart';
import 'package:deer_bookclub_app/widgets/animations/staggered_entrance.dart';
import 'package:deer_bookclub_app/widgets/avatars/profile_avatar_editor.dart';
import 'package:deer_bookclub_app/widgets/buttons/gradient_button.dart';
import 'package:deer_bookclub_app/widgets/buttons/gender_selector.dart';
import 'package:deer_bookclub_app/widgets/buttons/pressable_text_button.dart';
import 'package:deer_bookclub_app/widgets/headers/go_back_header_tab.dart';
import 'package:deer_bookclub_app/widgets/headers/step_progress_bar.dart';
import 'package:deer_bookclub_app/widgets/transitions/slide_route.dart';
import 'package:deer_bookclub_app/widgets/theme/app_colors.dart';

/// Onboarding — Step 1 of 4: profile picture, gender, bio.
class ProfileSetupPage extends StatefulWidget {
  const ProfileSetupPage({super.key});

  @override
  State<ProfileSetupPage> createState() => _ProfileSetupPageState();
}

class _ProfileSetupPageState extends State<ProfileSetupPage>
    with SingleTickerProviderStateMixin {
  /// Space the shared header takes below the status bar. Tweak if needed.
  static const _headerClear = 52.0;

  final _bioCtrl = TextEditingController();
  final _bioFocus = FocusNode();

  AvatarSelection _avatar = const AvatarSelection(defaultId: 'pfp1');
  String? _gender; // optional
  bool _busy = false; // blocks double taps on Continue / Skip / Back

  late final AnimationController _intro = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1100),
  );

  @override
  void initState() {
    super.initState();
    Future.delayed(const Duration(milliseconds: 120), () {
      if (mounted) _intro.forward();
    });
  }

  @override
  void dispose() {
    _intro.dispose();
    _bioCtrl.dispose();
    _bioFocus.dispose();
    super.dispose();
  }

  // ───────────────────────── actions ─────────────────────────

  void _snack(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context)
      ..clearSnackBars()
      ..showSnackBar(SnackBar(content: Text(message)));
  }

  /// Back to the login / register page. The user is already signed in after
  /// verifying, and AuthPage redirects signed-in users to the homepage, so we
  /// sign out first.
  Future<void> _goBackToAuth() async {
    if (_busy) return;
    setState(() => _busy = true);
    try {
      await Supabase.instance.client.auth.signOut();
      if (!mounted) return;
      Navigator.pushAndRemoveUntil(
        context,
        MaterialPageRoute(builder: (context) => const AuthPage()),
        (route) => false,
      );
    } catch (e) {
      debugPrint('GO BACK ERROR: $e');
      _snack('Something went wrong. Please try again.');
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _continue() async {
    if (_busy) return;
    FocusScope.of(context).unfocus();
    setState(() => _busy = true);

    try {
      final online = await NetworkGuard.ensureOnline(
        context,
        message: 'You\'re not connected to the internet.',
      );
      if (!online || !mounted) return;

      // Default avatar -> just the id. Custom -> upload, then store the URL.
      final file = _avatar.file;
      final String avatar = file != null
          ? await ProfileService.uploadAvatar(file)
          : (_avatar.defaultId ?? 'pfp1');

      await ProfileService.updateProfile(
        avatar: avatar,
        avatarFile: file,
        gender: _gender,
        bio: _bioCtrl.text,
      );

      if (!mounted) return;
      _goToNextStep();
    } catch (e) {
      debugPrint('PROFILE SETUP ERROR: $e');
      _snack(SafetyService.isBlockedWords(e)
            ? SafetyService.blockedWordsMessage
            : 'Couldn\'t save your profile. Please try again.');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  /// Header "Skip": saves nothing, just moves on.
  void _skip() {
    if (_busy) return;
    FocusScope.of(context).unfocus();
    _goToNextStep();
  }

  /// Slides Step 2 in from the right (carousel). Step 1 stays underneath so
  /// "Go Back" on Step 2 slides back to here.
  void _goToNextStep() {
    Navigator.push(context, SlideRoute(page: const InterestsPage()));
  }

  // ───────────────────────── UI ─────────────────────────

  Widget _enter(double start, double end, Widget child) =>
      StaggeredEntrance(parent: _intro, start: start, end: end, child: child);

  @override
  Widget build(BuildContext context) {
    // Read here: this context is above the Scaffold, so insets are intact.
    final keyboardOpen = MediaQuery.viewInsetsOf(context).bottom > 0;

    return Scaffold(
      backgroundColor: context.colors.page,
      body: Stack(
        children: [
          SafeArea(
            child: LayoutBuilder(
              builder: (context, c) {
                // Everything scales with the usable height (760 = full size).
                final h = c.maxHeight;
                final k = (h / 760).clamp(0.72, 1.0).toDouble();
                double g(double v) => v * k;

                final avatarSize = (150 * k).clamp(96.0, 150.0).toDouble();
                final chipH = (44 * k).clamp(40.0, 44.0).toDouble();
                final bioH = (96 * k).clamp(72.0, 100.0).toDouble();
                // the button never shrinks, so the gap above it gives the room
                final btnGap = g(14) - math.min((1 - k) * 50, 6);

                // Fixed-height column (= screen height) so Spacer works and the
                // bottom buttons keep their breathing room. It only scrolls
                // when the keyboard is open.
                final contentH = keyboardOpen ? math.max(h, 430.0) : h;
                final bottomPad = (32 * k).clamp(24.0, 32.0).toDouble();

                return GestureDetector(
                  behavior: HitTestBehavior.translucent,
                  onTap: () => FocusScope.of(context).unfocus(),
                  child: SingleChildScrollView(
                    physics: keyboardOpen
                        ? const ClampingScrollPhysics()
                        : const NeverScrollableScrollPhysics(),
                    keyboardDismissBehavior:
                        ScrollViewKeyboardDismissBehavior.onDrag,
                    child: SizedBox(
                      height: contentH,
                      child: Padding(
                        padding: EdgeInsets.fromLTRB(22, 0, 22, bottomPad),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            // room for the shared header overlay
                            const SizedBox(height: _headerClear),

                            // Avatar section collapses while typing the bio.
                            Reveal(
                              show: !keyboardOpen,
                              child: Padding(
                                padding: EdgeInsets.only(top: g(8)),
                                child: _enter(
                                  0.06,
                                  0.55,
                                  ProfileAvatarEditor(
                                    selection: _avatar,
                                    onChanged: (v) =>
                                        setState(() => _avatar = v),
                                    avatarSize: avatarSize,
                                    availableWidth: c.maxWidth - 44,
                                    gap: g(18),
                                  ),
                                ),
                              ),
                            ),

                            SizedBox(height: g(22)),
                            _enter(0.28, 0.65,
                                const FieldLabel('Gender (optional)')),
                            const SizedBox(height: 8),
                            _enter(
                              0.30,
                              0.67,
                              GenderSelector(
                                value: _gender,
                                chipHeight: chipH,
                                onChanged: (v) => setState(() => _gender = v),
                              ),
                            ),

                            SizedBox(height: g(18)),
                            _enter(0.38, 0.72,
                                const FieldLabel('Bio (optional)')),
                            const SizedBox(height: 8),
                            _enter(
                              0.40,
                              0.76,
                              AnimatedTextArea(
                                controller: _bioCtrl,
                                focusNode: _bioFocus,
                                hint:
                                    'Tell the club a little about your reading life',
                                maxLength: ProfileService.bioMaxLength,
                                height: bioH,
                              ),
                            ),

                            const Spacer(),
                            SizedBox(height: btnGap),

                            _enter(
                              0.50,
                              0.90,
                              GradientButton(
                                label: 'Continue',
                                loading: _busy,
                                onPressed: _continue,
                              ),
                            ),
                            const SizedBox(height: 2),
                            _enter(
                              0.58,
                              1.0,
                              Center(
                                child: PressableTextButton(
                                  label: 'Skip for now',
                                  onPressed: _busy ? null : _skip,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                );
              },
            ),
          ),

          // The one shared header: Go Back | progress bar | Skip
          GoBackHeaderTab(
            goBackLabel: 'Go Back',
            onPressed: _goBackToAuth,
            center: const StepProgressBar(step: 1, total: 4),
            actionLabel: 'Skip',
            onActionPressed: _busy ? null : _skip,
          ),
        ],
      ),
    );
  }
}