import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:deer_bookclub_app/models/goodreads_book.dart';
import 'package:deer_bookclub_app/screens/Auth/auth_widgets.dart'; // AuthTextField
import 'package:deer_bookclub_app/services/goodreads/goodreads_import_controller.dart';
import 'package:deer_bookclub_app/services/goodreads/goodreads_picker.dart';
import 'package:deer_bookclub_app/services/network_guard.dart';
import 'package:deer_bookclub_app/services/profile_service.dart';
import 'package:deer_bookclub_app/widgets/animations/staggered_entrance.dart';
import 'package:deer_bookclub_app/widgets/buttons/animated_gradient_button.dart';
import 'package:deer_bookclub_app/widgets/buttons/pressable_text_button.dart';
import 'package:deer_bookclub_app/widgets/goodreads/gr_widgets.dart';
import 'package:deer_bookclub_app/widgets/transitions/slide_route.dart';
import 'goodreads_export_sheet.dart';
import 'goodreads_file_page.dart';
import 'goodreads_shelf_page.dart';

/// Screen A — "Already tracking your books?"
class GoodreadsIntroPage extends StatefulWidget {
  const GoodreadsIntroPage({super.key});

  @override
  State<GoodreadsIntroPage> createState() => _GoodreadsIntroPageState();
}

class _GoodreadsIntroPageState extends State<GoodreadsIntroPage>
    with SingleTickerProviderStateMixin {
  final _ctrl = GoodreadsImportController.instance;
  final _urlCtrl = TextEditingController();
  final _urlFocus = FocusNode();

  String? _urlError;
  bool _urlSaved = false;
  bool _savingUrl = false;
  bool _picking = false;
  bool _showProfile = false;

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
    _urlCtrl.dispose();
    _urlFocus.dispose();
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
      Navigator.push(context, SlideRoute(page: const GoodreadsFilePage()));
    } catch (e) {
      debugPrint('PICK CSV ERROR: $e');
      _snack('Couldn\'t open that file. Please try again.');
    } finally {
      if (mounted) setState(() => _picking = false);
    }
  }

  /// Profile LINK only. It does not import books (Goodreads has no public
  /// API for a user's library).
  Future<void> _saveUrl() async {
    if (_savingUrl) return;
    final canonical = GoodreadsUrl.canonical(_urlCtrl.text);
    if (canonical == null) {
      setState(() => _urlError =
          'Enter a link like goodreads.com/user/show/12345678');
      return;
    }
    FocusScope.of(context).unfocus();
    setState(() => _savingUrl = true);
    try {
      final online = await NetworkGuard.ensureOnline(
        context,
        message: 'You\'re not connected to the internet.',
      );
      if (!online || !mounted) return;
      await ProfileService.applyUpdates({'goodreads_url': canonical});
      if (!mounted) return;
      setState(() {
        _urlCtrl.text = canonical;
        _urlSaved = true;
      });
    } catch (e) {
      debugPrint('SAVE GOODREADS URL ERROR: $e');
      _snack('Couldn\'t save your profile link. Please try again.');
    } finally {
      if (mounted) setState(() => _savingUrl = false);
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
              decoration: const BoxDecoration(
                  color: Colors.white, shape: BoxShape.circle),
              child: Text('$n',
                  style: GoogleFonts.figtree(
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                      color: kBrandPink)),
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
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: kFieldBorder),
                ),
                child: const Icon(Icons.description_outlined,
                    color: kBrandPink, size: 22),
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
            'Goodreads doesn\'t allow apps to connect to your account, so we use the file it lets you download. Read, Currently Reading and Did Not Finish books come over with ratings and dates when available.',
            style: GoogleFonts.figtree(
                fontSize: 13.5, height: 1.4, color: const Color(0xFF6E6E6E)),
          ),
          const SizedBox(height: 14),
          _stepLabel(1, 'Export from Goodreads'),
          SocialAuthButton(
            icon: const Icon(Icons.open_in_new_rounded,
                size: 20, color: kBrandPink),
            label: 'Open Goodreads',
            onPressed: _openGoodreads,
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

  Widget _profileCard() {
    return TintCard(
      plain: true,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Add your Goodreads profile',
              style: GoogleFonts.breeSerif(fontSize: 17)),
          const SizedBox(height: 4),
          Text(
            'This only links your profile. It doesn\'t import your books.',
            style: GoogleFonts.figtree(fontSize: 13, color: const Color(0xFF7C7C7C)),
          ),
          const SizedBox(height: 14),
          AuthTextField(
            label: 'Goodreads profile URL',
            hint: 'goodreads.com/user/show/…',
            controller: _urlCtrl,
            focusNode: _urlFocus,
            keyboardType: TextInputType.url,
            textInputAction: TextInputAction.done,
            verticalPadding: 13,
            errorText: _urlError,
            success: _urlSaved && _urlError == null,
            footer: _urlSaved
                ? Row(
                    key: const ValueKey('url-saved'),
                    children: [
                      const Icon(Icons.check_rounded,
                          size: 16, color: kSuccessGreen),
                      const SizedBox(width: 6),
                      Text('Profile link saved',
                          style: GoogleFonts.figtree(
                              fontSize: 12.5, color: kSuccessGreen)),
                    ],
                  )
                : null,
            onChanged: (_) {
              if (_urlError != null || _urlSaved) {
                setState(() {
                  _urlError = null;
                  _urlSaved = false;
                });
              }
            },
            onSubmitted: (_) => _saveUrl(),
          ),
          const SizedBox(height: 12),
          AnimatedGradientButton(
            label: 'Save profile link',
            loading: _savingUrl,
            height: 46,
            onPressed: _saveUrl,
          ),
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
                      fontSize: 13.5, color: const Color(0xFF6E6E6E)),
                ),
                const SizedBox(height: 12),
                AnimatedGradientButton(
                  label: 'Review your books',
                  height: 46,
                  onPressed: () => Navigator.push(
                      context, SlideRoute(page: const GoodreadsShelfPage())),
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
      backgroundColor: Colors.white,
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
                      padding: const EdgeInsets.fromLTRB(22, kHeaderClear + 8, 22, 16),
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
                          _enter(
                            0.3,
                            0.7,
                            Center(
                              child: TextLink(
                                _showProfile
                                    ? 'Hide profile link'
                                    : 'Just link my Goodreads profile',
                                onTap: () =>
                                    setState(() => _showProfile = !_showProfile),
                              ),
                            ),
                          ),
                          Reveal(
                            show: _showProfile,
                            child: Padding(
                              padding: const EdgeInsets.only(top: 4),
                              child: _profileCard(),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.only(bottom: 20),
                    child: PressableTextButton(
                      label: 'Skip for now',
                      onPressed: () => finishOnboarding(context),
                    ),
                  ),
                ],
              ),
            ),
          ),
          goodreadsHeader(
            onBack: () => Navigator.pop(context),
            onSkip: () => finishOnboarding(context),
          ),
        ],
      ),
    );
  }
}