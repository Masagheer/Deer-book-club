import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:deer_bookclub_app/screens/Auth/auth_widgets.dart'; // SocialAuthButton
import 'package:deer_bookclub_app/services/goodreads/goodreads_import_controller.dart';
import 'package:deer_bookclub_app/services/goodreads/goodreads_picker.dart';
import 'package:deer_bookclub_app/widgets/animations/staggered_entrance.dart';
import 'package:deer_bookclub_app/widgets/buttons/animated_gradient_button.dart';
import 'package:deer_bookclub_app/widgets/buttons/pressable_text_button.dart';
import 'package:deer_bookclub_app/widgets/goodreads/gr_widgets.dart';
import 'package:deer_bookclub_app/widgets/transitions/slide_route.dart';
import 'goodreads_export_sheet.dart';
import 'goodreads_file_page.dart';
import 'goodreads_flow.dart';
import 'goodreads_shelf_page.dart';
import 'package:deer_bookclub_app/widgets/theme/app_colors.dart';

/// Onboarding step 3 of 4 — "Already tracking your books?" (import the Read shelf)
class GoodreadsIntroPage extends StatefulWidget {
  /// False when opened from account settings or the "books are ready" popup.
  final bool onboarding;

  const GoodreadsIntroPage({super.key, this.onboarding = true});

  @override
  State<GoodreadsIntroPage> createState() => _GoodreadsIntroPageState();
}

class _GoodreadsIntroPageState extends State<GoodreadsIntroPage>
    with SingleTickerProviderStateMixin {
  final _ctrl = GoodreadsImportController.instance;
  bool _picking = false;

  late final AnimationController _intro = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1000),
  );

  @override
  void initState() {
    super.initState();
    _ctrl.restoreDraft(); // an unfinished import shows up as a resume card
    Future.delayed(const Duration(milliseconds: 200), () {
      if (mounted) _intro.forward();
    });
  }

  @override
  void dispose() {
    _intro.dispose();
    super.dispose();
  }

  void _snack(String m) {
    if (!mounted) return;
    ScaffoldMessenger.of(context)
      ..clearSnackBars()
      ..showSnackBar(SnackBar(content: Text(m)));
  }

  Future<void> _pickCsv() async {
    if (_picking) return;
    setState(() => _picking = true);
    try {
      final picked = await pickGoodreadsCsv();
      if (!picked || !mounted) return;
      Navigator.push(context, SlideRoute(page: GoodreadsFilePage(onboarding: widget.onboarding)));
    } catch (e) {
      debugPrint('PICK CSV ERROR: $e');
      _snack('Couldn\'t open that file. Please try again.');
    } finally {
      if (mounted) setState(() => _picking = false);
    }
  }

  /// Goodreads has no public API any more, so a real "connect" isn't possible.
  /// The closest thing: open Goodreads' Import/Export page in an in-app browser
  /// (sign in there if needed), download the file, then come back and upload it.
  Future<void> _openGoodreads() async {
    final uri = Uri.parse('https://www.goodreads.com/review/import');
    try {
      var ok = await launchUrl(uri, mode: LaunchMode.inAppBrowserView);
      if (!ok) ok = await launchUrl(uri, mode: LaunchMode.externalApplication);
      if (!ok) _snack('Couldn\'t open Goodreads.');
    } catch (e) {
      debugPrint('OPEN GOODREADS ERROR: $e');
      _snack('Couldn\'t open Goodreads.');
    }
  }

  Widget _enter(double s, double e, Widget child) =>
      StaggeredEntrance(parent: _intro, start: s, end: e, child: child);

  Widget _stepLabel(int n, String text) => Padding(
        padding: const EdgeInsets.only(bottom: 8),
        child: Row(
          children: [
            Container(
              width: 22,
              height: 22,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                  color: context.colors.card, shape: BoxShape.circle),
              child: Text('$n',
                  style: GoogleFonts.figtree(
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                      color: context.colors.accent)),
            ),
            const SizedBox(width: 8),
            Text(text,
                style: GoogleFonts.figtree(
                    fontSize: 13.5, fontWeight: FontWeight.w600)),
          ],
        ),
      );

  Widget _csvCard() {
    return TintCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  color: context.colors.card,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: context.colors.fieldBorder),
                ),
                child: Icon(Icons.description_outlined,
                    color: context.colors.accent, size: 22),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Eyebrow('Import your library'),
                    const SizedBox(height: 2),
                    Text('Import from Goodreads',
                        style: GoogleFonts.breeSerif(fontSize: 19)),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Text(
            'Goodreads doesn\'t let apps connect to your account, so we use the file it lets you download. Every book on your Read shelf comes over, with your rating and reading date when you have them.',
            style: GoogleFonts.figtree(
                fontSize: 13.5, height: 1.4, color: context.colors.textSoft),
          ),
          const SizedBox(height: 14),
          _stepLabel(1, 'Export from Goodreads'),
          SocialAuthButton(
            icon: Icon(Icons.open_in_new_rounded,
                size: 20, color: context.colors.accent),
            label: 'Open Goodreads',
            onPressed: _openGoodreads,
          ),
          const SizedBox(height: 8),
          Text(
            'Not downloading? Try goodreads.com in your phone\'s browser instead of the Goodreads app.',
            style: GoogleFonts.figtree(
                fontSize: 12.5, height: 1.35, color: context.colors.textHint),
          ),
          const SizedBox(height: 14),
          _stepLabel(2, 'Upload the file you downloaded'),
          AnimatedGradientButton(
            label: 'Upload Goodreads CSV',
            loading: _picking,
            onPressed: _pickCsv,
          ),
          TextLink('How do I export my Goodreads library?',
              onTap: () => showGoodreadsExportSheet(context)),
        ],
      ),
    );
  }

  Widget _resumeCard() {
    return ListenableBuilder(
      listenable: _ctrl,
      builder: (context, _) {
        if (!_ctrl.hasResumable) return const SizedBox.shrink();
        return Padding(
          padding: const EdgeInsets.only(bottom: 14),
          child: TintCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Pick up where you left off',
                    style: GoogleFonts.breeSerif(fontSize: 17)),
                const SizedBox(height: 4),
                Text(
                  '${_ctrl.eligibleCount} books from your last import are waiting for review.',
                  style: GoogleFonts.figtree(
                      fontSize: 13.5, color: context.colors.textSoft),
                ),
                const SizedBox(height: 12),
                AnimatedGradientButton(
                  label: 'Review your books',
                  height: 46,
                  onPressed: () => Navigator.push(
                      context, SlideRoute(page: GoodreadsShelfPage(onboarding: widget.onboarding))),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: context.colors.page,
      body: Stack(
        children: [
          SafeArea(
            child: Column(
              children: [
                Expanded(
                  child: SingleChildScrollView(
                    physics: const ClampingScrollPhysics(),
                    padding:
                        const EdgeInsets.fromLTRB(22, kHeaderClear + 8, 22, 16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        _enter(0.0, 0.4, const Eyebrow('Reading history')),
                        const SizedBox(height: 6),
                        _enter(0.04, 0.44,
                            const PageTitle('Already tracking your books?')),
                        const SizedBox(height: 8),
                        _enter(
                            0.08,
                            0.48,
                            const PageSubtitle(
                                'Bring your reading history to Deer Bookclub. Your past reads deserve a place here, too.')),
                        const SizedBox(height: 20),
                        _resumeCard(),
                        _enter(0.2, 0.6, _csvCard()),
                      ],
                    ),
                  ),
                ),
                if (widget.onboarding)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 20),
                    child: PressableTextButton(
                      label: 'Skip for now',
                      onPressed: () => openProfileStep(context),
                    ),
                  ),
              ],
            ),
          ),
          goodreadsHeader(
            onboarding: widget.onboarding,
            onBack: () => Navigator.pop(context),
            onSkip: () => openProfileStep(context),
          ),
        ],
      ),
    );
  }
}
