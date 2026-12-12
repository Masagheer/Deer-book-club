import 'dart:io';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../homepage.dart';
import 'package:deer_bookclub_app/services/network_guard.dart';
import 'package:deer_bookclub_app/services/profile_service.dart';
import 'package:deer_bookclub_app/widgets/Fields/image_picker.dart'; // existing pick + crop
import 'package:deer_bookclub_app/widgets/Fields/animated_text_area.dart';
import 'package:deer_bookclub_app/widgets/animations/reveal.dart';
import 'package:deer_bookclub_app/widgets/animations/staggered_entrance.dart';
import 'package:deer_bookclub_app/widgets/avatars/avatar_preview.dart';
import 'package:deer_bookclub_app/widgets/avatars/default_avatar_picker.dart';
import 'package:deer_bookclub_app/widgets/avatars/user_avatar.dart';
import 'package:deer_bookclub_app/widgets/buttons/animated_gradient_button.dart';
import 'package:deer_bookclub_app/widgets/buttons/pressable_text_button.dart';
import 'package:deer_bookclub_app/widgets/buttons/selectable_chip.dart';
import 'package:deer_bookclub_app/widgets/headers/onboarding_header.dart';

/// Onboarding — Step 1 of 4: profile picture, gender, bio.
class ProfileSetupPage extends StatefulWidget {
  const ProfileSetupPage({super.key});

  @override
  State<ProfileSetupPage> createState() => _ProfileSetupPageState();
}

class _ProfileSetupPageState extends State<ProfileSetupPage>
    with SingleTickerProviderStateMixin {
  static const _genders = <List<String>>[
    ['female', 'Female'],
    ['male', 'Male'],
    ['prefer_not_to_say', 'Prefer not to say'],
  ];

  final _bioCtrl = TextEditingController();
  final _bioFocus = FocusNode();

  // Avatar: either a bundled default id, or a custom cropped file.
  String? _defaultId = AvatarRef.fallbackId;
  File? _customFile;
  int _avatarVersion = 0;

  String? _gender; // optional
  bool _busy = false; // blocks double taps on Continue / Skip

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

  void _pickDefault(String id) {
    if (_defaultId == id) return;
    setState(() {
      _defaultId = id;
      _avatarVersion++;
    });
  }

  void _onCustomImage(File? image) {
    if (image == null) return;
    FileImage(image).evict(); // drop any stale cached copy of this path
    setState(() {
      _customFile = image;
      _defaultId = null; // custom wins, no default highlighted
      _avatarVersion++;
    });
  }

  void _snack(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context)
      ..clearSnackBars()
      ..showSnackBar(SnackBar(content: Text(message)));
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
      String avatar;
      File? uploaded;
      if (_defaultId != null) {
        avatar = _defaultId!;
      } else {
        uploaded = _customFile;
        avatar = await ProfileService.uploadAvatar(uploaded!);
      }

      await ProfileService.updateProfile(
        avatar: avatar,
        avatarFile: uploaded,
        gender: _gender,
        bio: _bioCtrl.text,
      );

      if (!mounted) return;
      _goToNextStep();
    } catch (e) {
      debugPrint('PROFILE SETUP ERROR: $e');
      _snack('Couldn\'t save your profile. Please try again.');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  void _skip() {
    if (_busy) return;
    FocusScope.of(context).unfocus();
    _goToNextStep();
  }

  /// TODO: replace HomePage with Onboarding Step 2 once it exists.
  void _goToNextStep() {
    Navigator.pushAndRemoveUntil(
      context,
      MaterialPageRoute(builder: (context) => const HomePage()),
      (route) => false,
    );
  }

  // ───────────────────────── UI ─────────────────────────

  Widget _enter(double start, double end, Widget child) =>
      StaggeredEntrance(parent: _intro, start: start, end: end, child: child);

  Widget _label(String text) => Text(
        text,
        style: GoogleFonts.figtree(
          fontSize: 14,
          fontWeight: FontWeight.w500,
          color: Colors.black.withValues(alpha: 0.7),
        ),
      );

  @override
  Widget build(BuildContext context) {
    // Read here: this context is above the Scaffold, so insets are intact.
    final keyboardOpen = MediaQuery.viewInsetsOf(context).bottom > 0;

    return Scaffold(
      backgroundColor: Colors.white,
      body: SafeArea(
        child: LayoutBuilder(
          builder: (context, c) {
            // Everything scales with the usable height (760 = full size).
            final h = c.maxHeight;
            final k = (h / 760).clamp(0.72, 1.0).toDouble();
            double g(double v) => v * k;

            final avatarSize = (150 * k).clamp(96.0, 150.0).toDouble();
            final chipH = (44 * k).clamp(40.0, 44.0).toDouble();
            final bioH = (96 * k).clamp(72.0, 100.0).toDouble();
            final btnH = (50 * k).clamp(44.0, 50.0).toDouble();

            return GestureDetector(
              behavior: HitTestBehavior.translucent,
              onTap: () => FocusScope.of(context).unfocus(),
              child: CustomScrollView(
                physics: keyboardOpen
                    ? const ClampingScrollPhysics()
                    : const NeverScrollableScrollPhysics(),
                keyboardDismissBehavior:
                    ScrollViewKeyboardDismissBehavior.onDrag,
                slivers: [
                  SliverPadding(
                    padding: EdgeInsets.fromLTRB(
                        22, 0, 22, g(28).clamp(20.0, 28.0).toDouble()),
                    sliver: SliverFillRemaining(
                      hasScrollBody: false,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          SizedBox(height: g(8)),

                          // Step 1 of 4. No back button: the email is verified
                          // and the OTP page was removed from the stack.
                          _enter(
                            0.0,
                            0.35,
                            const OnboardingHeader(step: 1, total: 4),
                          ),

                          // Avatar section collapses while typing the bio.
                          Reveal(
                            show: !keyboardOpen,
                            child: Column(
                              children: [
                                SizedBox(height: g(14)),
                                _enter(
                                  0.06,
                                  0.45,
                                  Center(
                                    child: AvatarPreview(
                                      size: avatarSize,
                                      defaultId: _defaultId,
                                      file: _defaultId == null
                                          ? _customFile
                                          : null,
                                      version: _avatarVersion,
                                      // Existing pick + crop flow, invisible,
                                      // sitting on top of the big avatar.
                                      tapLayer: Opacity(
                                        opacity: 0,
                                        child: CustomImagePicker(
                                          imageWidth: avatarSize,
                                          editIconWidth: 30,
                                          onImageSelected: (image) =>
                                              _onCustomImage(image),
                                        ),
                                      ),
                                    ),
                                  ),
                                ),
                                SizedBox(height: g(18)),
                                _enter(
                                  0.16,
                                  0.55,
                                  DefaultAvatarPicker(
                                    selectedId: _defaultId,
                                    onSelected: _pickDefault,
                                    availableWidth: c.maxWidth - 44,
                                  ),
                                ),
                                const SizedBox(height: 4),
                                Center(
                                  child: Text(
                                    'Pick one of ours or upload your own',
                                    style: GoogleFonts.figtree(
                                      fontSize: 13,
                                      color: Colors.black
                                          .withValues(alpha: 0.6),
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),

                          SizedBox(height: g(22)),
                          _enter(0.28, 0.65, _label('Gender (optional)')),
                          const SizedBox(height: 8),
                          _enter(
                            0.30,
                            0.67,
                            Wrap(
                              spacing: 10,
                              runSpacing: 10,
                              children: [
                                for (final gd in _genders)
                                  SelectableChip(
                                    label: gd[1],
                                    height: chipH,
                                    selected: _gender == gd[0],
                                    // tap again to un-select: never forced
                                    onTap: () => setState(() => _gender =
                                        _gender == gd[0] ? null : gd[0]),
                                  ),
                              ],
                            ),
                          ),

                          SizedBox(height: g(18)),
                          _enter(0.38, 0.72, _label('Bio (optional)')),
                          const SizedBox(height: 8),
                          _enter(
                            0.40,
                            0.76,
                            AnimatedTextArea(
                              controller: _bioCtrl,
                              focusNode: _bioFocus,
                              hint: 'Tell the club a little about your reading life',
                              maxLength: ProfileService.bioMaxLength,
                              height: bioH,
                            ),
                          ),

                          const Spacer(),
                          SizedBox(height: g(14)),

                          _enter(
                            0.50,
                            0.90,
                            AnimatedGradientButton(
                              label: 'Continue',
                              loading: _busy,
                              height: btnH,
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
                ],
              ),
            );
          },
        ),
      ),
    );
  }
}