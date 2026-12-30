import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:deer_bookclub_app/models/goodreads_book.dart';
import 'package:deer_bookclub_app/services/goodreads/goodreads_import_controller.dart';
import 'package:deer_bookclub_app/services/goodreads/goodreads_picker.dart';
import 'package:deer_bookclub_app/widgets/buttons/animated_gradient_button.dart';
import 'package:deer_bookclub_app/widgets/buttons/pressable_text_button.dart';
import 'package:deer_bookclub_app/widgets/goodreads/gr_widgets.dart';
import 'goodreads_flow.dart';
import 'package:deer_bookclub_app/widgets/transitions/slide_route.dart';
import 'goodreads_export_sheet.dart';
import 'goodreads_finding_page.dart';
import 'package:deer_bookclub_app/widgets/theme/app_colors.dart';

/// Screen C — file selected (and the file-level error screens F).
class GoodreadsFilePage extends StatelessWidget {
  /// False when opened from account settings or the "books are ready" popup.
  final bool onboarding;

  const GoodreadsFilePage({super.key, this.onboarding = true});

  ({String title, String subtitle, String pill}) _copy(ImportErrorKind k) {
    switch (k) {
      case ImportErrorKind.invalid:
        return (
          title: 'This CSV can\'t be read',
          subtitle: 'The file looks damaged or isn\'t a valid CSV.',
          pill: 'Invalid CSV'
        );
      case ImportErrorKind.empty:
        return (
          title: 'This export is empty',
          subtitle: 'We couldn\'t find any books in this file.',
          pill: 'No books found'
        );
      case ImportErrorKind.unsupportedFormat:
        return (
          title: 'This file isn\'t supported',
          subtitle: 'We can only import the CSV that Goodreads gives you.',
          pill: 'Unsupported format'
        );
      case ImportErrorKind.unsupportedStructure:
        return (
          title: 'This isn\'t a Goodreads export',
          subtitle: 'The columns don\'t match a Goodreads library export.',
          pill: 'Unexpected columns'
        );
      case ImportErrorKind.noEligible:
        return (
          title: 'No books to import',
          subtitle: 'We couldn\'t find any books on your Read shelf in this file.',
          pill: 'No read books'
        );
      default:
        return (
          title: 'The import stopped',
          subtitle: 'Something went wrong while reading your file.',
          pill: 'Couldn\'t finish'
        );
    }
  }

  Future<void> _replace(BuildContext context) async {
    try {
      await pickGoodreadsCsv();
    } catch (_) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Couldn\'t open that file.')));
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final ctrl = GoodreadsImportController.instance;

    return Scaffold(
      backgroundColor: context.colors.page,
      body: Stack(
        children: [
          SafeArea(
            child: ListenableBuilder(
              listenable: ctrl,
              builder: (context, _) {
                final err = ctrl.phase == ImportPhase.failed ? ctrl.error : null;
                final ok = err == null &&
                    (ctrl.phase == ImportPhase.fileReady ||
                        ctrl.isRunning ||
                        ctrl.hasResumable);
                final c = err == null ? null : _copy(err.kind);

                return Column(
                  children: [
                    Expanded(
                      child: SingleChildScrollView(
                        physics: const ClampingScrollPhysics(),
                        padding:
                            const EdgeInsets.fromLTRB(22, kHeaderClear + 8, 22, 16),
                        child: AnimatedSwitcher(
                          duration: const Duration(milliseconds: 250),
                          child: Column(
                            key: ValueKey(err?.kind),
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Eyebrow(ok ? 'File selected' : 'Check your file'),
                              const SizedBox(height: 6),
                              PageTitle(ok ? 'Your file is ready' : (c?.title ?? 'Checking your file…')),
                              const SizedBox(height: 8),
                              PageSubtitle(ok
                                  ? 'We\'ll pick out the books on your Read shelf.'
                                  : (c?.subtitle ?? 'One moment.')),
                              const SizedBox(height: 20),
                              TintCard(
                                plain: true,
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Row(
                                      children: [
                                        Icon(Icons.description_outlined,
                                            color: context.colors.accent, size: 26),
                                        const SizedBox(width: 12),
                                        Expanded(
                                          child: Column(
                                            crossAxisAlignment:
                                                CrossAxisAlignment.start,
                                            children: [
                                              Text(
                                                ctrl.fileName ?? 'goodreads_library_export.csv',
                                                maxLines: 1,
                                                overflow: TextOverflow.ellipsis,
                                                style: GoogleFonts.breeSerif(fontSize: 16),
                                              ),
                                              Text(
                                                'CSV · ${formatBytes(ctrl.fileSize)}',
                                                style: GoogleFonts.figtree(
                                                    fontSize: 12.5, color: context.colors.textHint),
                                              ),
                                            ],
                                          ),
                                        ),
                                      ],
                                    ),
                                    const SizedBox(height: 12),
                                    StatusPill(
                                      label: ok ? 'Validated' : (c?.pill ?? 'Checking'),
                                      background: ok
                                          ? context.colors.successTint
                                          : context.colors.pinkTint,
                                      foreground: ok ? context.colors.success : context.colors.accent,
                                    ),
                                    const SizedBox(height: 10),
                                    Text(
                                      ok
                                          ? 'This looks like a Goodreads library export. It\'s read on your phone and never uploaded.'
                                          : (err?.message ?? ''),
                                      style: GoogleFonts.figtree(
                                          fontSize: 13.5,
                                          height: 1.4,
                                          color: context.colors.textSoft),
                                    ),
                                    TextLink('Replace file',
                                        center: false,
                                        onTap: () => _replace(context)),
                                  ],
                                ),
                              ),
                              const SizedBox(height: 14),
                              TintCard(
                                child: ok
                                    ? Text(
                                        'You\'ll get the final say. Nothing is added to your library until you review your books and confirm.',
                                        style: GoogleFonts.figtree(
                                            fontSize: 13.5, height: 1.4),
                                      )
                                    : Column(
                                        crossAxisAlignment: CrossAxisAlignment.start,
                                        children: [
                                          Text('Need a new export?',
                                              style: GoogleFonts.breeSerif(fontSize: 16)),
                                          const SizedBox(height: 4),
                                          Text(
                                            'Download it again from the Goodreads website (not the app) and upload the file without editing it.',
                                            style: GoogleFonts.figtree(
                                                fontSize: 13.5,
                                                height: 1.4,
                                                color: context.colors.textSoft),
                                          ),
                                          TextLink('Open export instructions',
                                              center: false,
                                              onTap: () => showGoodreadsExportSheet(context)),
                                        ],
                                      ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                    Padding(
                      padding: const EdgeInsets.fromLTRB(22, 0, 22, 20),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          AnimatedGradientButton(
                            label: ok ? 'Continue' : 'Choose another file',
                            enabled: ok || err != null,
                            onPressed: () {
                              if (ok) {
                                // coming back to a running or finished import
                                // shows it instead of starting over
                                if (!ctrl.isRunning && !ctrl.hasResumable) {
                                  ctrl.start();
                                }
                                Navigator.push(
                                    context, SlideRoute(page: GoodreadsFindingPage(onboarding: onboarding)));
                              } else {
                                _replace(context);
                              }
                            },
                          ),
                          if (onboarding)
                            PressableTextButton(
                              label: 'Skip for now',
                              onPressed: () => openProfileStep(context),
                            ),
                        ],
                      ),
                    ),
                  ],
                );
              },
            ),
          ),
          goodreadsHeader(
            onboarding: onboarding,
            onBack: () => Navigator.pop(context),
            onSkip: () => openProfileStep(context),
          ),
        ],
      ),
    );
  }
}
