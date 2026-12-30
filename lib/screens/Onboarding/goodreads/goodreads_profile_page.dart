import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:deer_bookclub_app/models/goodreads_book.dart';
import 'package:deer_bookclub_app/services/network_guard.dart';
import 'package:deer_bookclub_app/services/profile_service.dart';
import 'package:deer_bookclub_app/widgets/animations/staggered_entrance.dart';
import 'package:deer_bookclub_app/widgets/buttons/animated_gradient_button.dart';
import 'package:deer_bookclub_app/widgets/buttons/pressable_text_button.dart';
import 'package:deer_bookclub_app/widgets/goodreads/goodreads_link_field.dart';
import 'package:deer_bookclub_app/widgets/goodreads/gr_widgets.dart';
import 'package:deer_bookclub_app/widgets/transitions/slide_route.dart';
import 'package:deer_bookclub_app/widgets/theme/app_colors.dart';

/// Moves to onboarding step 4. Everything above the Goodreads intro page
/// (file page, finding page, shelf page, popups) is removed from the stack,
/// so "Go Back" from step 4 lands on the intro page.
void openProfileStep(BuildContext context) {
  Navigator.pushAndRemoveUntil(
    context,
    SlideRoute(page: const GoodreadsProfilePage()),
    (route) => route.isFirst || route.settings.name == kGoodreadsIntroRoute,
  );
}

/// Onboarding step 4 of 4 — add the Goodreads profile link (the last step).
class GoodreadsProfilePage extends StatefulWidget {
  const GoodreadsProfilePage({super.key});

  @override
  State<GoodreadsProfilePage> createState() => _GoodreadsProfilePageState();
}

class _GoodreadsProfilePageState extends State<GoodreadsProfilePage>
    with SingleTickerProviderStateMixin {
  final _urlCtrl = TextEditingController();
  String? _error;
  bool _busy = false;

  late final AnimationController _intro = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 900),
  );

  @override
  void initState() {
    super.initState();
    Future.delayed(const Duration(milliseconds: 200), () {
      if (mounted) _intro.forward();
    });
  }

  @override
  void dispose() {
    _intro.dispose();
    _urlCtrl.dispose();
    super.dispose();
  }

  String? get _clean => GoodreadsUrl.extract(_urlCtrl.text);

  void _snack(String m) {
    if (!mounted) return;
    ScaffoldMessenger.of(context)
      ..clearSnackBars()
      ..showSnackBar(SnackBar(content: Text(m)));
  }

  Future<void> _save() async {
    if (_busy) return;
    FocusScope.of(context).unfocus();
    final link = _clean;
    if (link == null) {
      setState(() => _error = GoodreadsLinkField.invalidMessage);
      return;
    }
    setState(() => _busy = true);
    try {
      final online = await NetworkGuard.ensureOnline(
        context,
        message: 'You\'re not connected to the internet.',
      );
      if (!online || !mounted) return;
      await ProfileService.applyUpdates({'goodreads_url': link});
      if (!mounted) return;
      finishOnboarding(context);
    } catch (e) {
      debugPrint('SAVE GOODREADS URL ERROR: $e');
      _snack('Couldn\'t save your profile link. Please try again.');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Widget _enter(double s, double e, Widget child) =>
      StaggeredEntrance(parent: _intro, start: s, end: e, child: child);

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: context.colors.page,
      body: Stack(
        children: [
          SafeArea(
            child: GestureDetector(
              behavior: HitTestBehavior.translucent,
              onTap: () => FocusScope.of(context).unfocus(),
              child: Column(
                children: [
                  Expanded(
                    child: SingleChildScrollView(
                      physics: const ClampingScrollPhysics(),
                      keyboardDismissBehavior:
                          ScrollViewKeyboardDismissBehavior.onDrag,
                      padding: const EdgeInsets.fromLTRB(
                          22, kHeaderClear + 8, 22, 16),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          _enter(0.0, 0.4, const Eyebrow('Last step')),
                          const SizedBox(height: 6),
                          _enter(0.04, 0.44,
                              const PageTitle('Add your Goodreads profile')),
                          const SizedBox(height: 8),
                          _enter(
                            0.08,
                            0.48,
                            const PageSubtitle(
                                'This only links your profile so other readers can find you. It doesn\'t import any books.'),
                          ),
                          const SizedBox(height: 22),
                          _enter(
                            0.2,
                            0.6,
                            GoodreadsLinkField(
                              controller: _urlCtrl,
                              error: _error,
                              onChanged: () => setState(() => _error = null),
                              onSubmitted: _save,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.fromLTRB(22, 0, 22, 20),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        AnimatedGradientButton(
                          label: 'Save and finish',
                          loading: _busy,
                          enabled: _urlCtrl.text.trim().isNotEmpty,
                          onPressed: _save,
                        ),
                        PressableTextButton(
                          label: 'Skip for now',
                          onPressed:
                              _busy ? null : () => finishOnboarding(context),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
          goodreadsHeader(
            step: 4,
            onBack: () => Navigator.pop(context),
            onSkip: _busy ? null : () => finishOnboarding(context),
          ),
        ],
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────
// "How do I find my link?" (same sheet style as the export instructions)
// ─────────────────────────────────────────────────────────────────────────
Future<void> showGoodreadsProfileHelpSheet(BuildContext context) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    barrierColor: Colors.black.withValues(alpha: 0.35),
    clipBehavior: Clip.antiAlias,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(26)),
    ),
    builder: (_) => const _ProfileHelpSheet(),
  );
}

class _ProfileHelpSheet extends StatelessWidget {
  const _ProfileHelpSheet();

  Widget _step(BuildContext context, int n, String title, String body) {
    return TintCard(
      plain: true,
      padding: const EdgeInsets.all(14),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 30,
            height: 30,
            alignment: Alignment.center,
            decoration:
                BoxDecoration(color: context.colors.pinkTint, shape: BoxShape.circle),
            child: Text('$n',
                style: GoogleFonts.breeSerif(fontSize: 15, color: context.colors.accent)),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: GoogleFonts.breeSerif(fontSize: 16)),
                const SizedBox(height: 3),
                Text(
                  body,
                  style: GoogleFonts.figtree(
                      fontSize: 13.5,
                      height: 1.35,
                      color: context.colors.textSoft),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final bottom = MediaQuery.paddingOf(context).bottom;
    return FractionallySizedBox(
      heightFactor: 0.88,
      child: Column(
        children: [
          const SizedBox(height: 10),
          Container(
            width: 40,
            height: 4,
            decoration: BoxDecoration(
              color: context.colors.handle,
              borderRadius: BorderRadius.circular(2),
            ),
          ),
          Expanded(
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(22, 22, 22, 12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Eyebrow('Goodreads profile'),
                  const SizedBox(height: 8),
                  const PageTitle('Find your profile link'),
                  const SizedBox(height: 8),
                  const PageSubtitle(
                      'You can copy it from the Goodreads app in a few taps.'),
                  const SizedBox(height: 18),
                  _step(context, 1, 'Open the Goodreads app',
                      'Sign in if you aren\'t already.'),
                  const SizedBox(height: 10),
                  _step(context, 2, 'Tap More',
                      'It\'s the last button on the bottom bar, at the bottom right.'),
                  const SizedBox(height: 10),
                  _step(context, 3, 'Tap My Profile',
                      'Your own profile page opens.'),
                  const SizedBox(height: 10),
                  _step(context, 4, 'Tap the share icon',
                      'It\'s at the top right of your profile. Choose Copy link.'),
                  const SizedBox(height: 10),
                  _step(context, 5, 'Come back and paste it',
                      'The copied text says something like "Check out my profile on Goodreads!" before the link. You don\'t need to remove it. We keep only the link.'),
                ],
              ),
            ),
          ),
          Padding(
            padding: EdgeInsets.fromLTRB(22, 8, 22, 12 + bottom),
            child: AnimatedGradientButton(
              label: 'Got it',
              onPressed: () => Navigator.of(context).pop(),
            ),
          ),
        ],
      ),
    );
  }
}
