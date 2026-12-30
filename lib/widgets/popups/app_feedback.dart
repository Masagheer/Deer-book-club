import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import 'package:deer_bookclub_app/services/app_feedback.dart';
import 'package:deer_bookclub_app/services/network_guard.dart';
import 'package:deer_bookclub_app/widgets/Fields/textarea_field.dart';
import 'package:deer_bookclub_app/widgets/buttons/animated_gradient_button.dart';
import 'package:deer_bookclub_app/widgets/layout/step_page.dart';
import 'package:deer_bookclub_app/widgets/theme/app_colors.dart';

/// Five stars to tap.
class _Stars extends StatelessWidget {
  final int picked;
  final double size;
  final ValueChanged<int> onPick;
  const _Stars({required this.picked, required this.size, required this.onPick});

  @override
  Widget build(BuildContext context) => Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          for (var n = 1; n <= 5; n++)
            IconButton(
              tooltip: n == 1 ? '1 star' : '$n stars',
              onPressed: () => onPick(n),
              icon: Icon(
                n <= picked ? Icons.star_rounded : Icons.star_border_rounded,
                size: size,
                color: context.colors.accent,
              ),
            ),
        ],
      );
}

/// Asks what someone thinks of the app. True when they sent an answer.
Future<bool> showAppFeedback(BuildContext context, {int stars = 0}) async {
  final sent = await showModalBottomSheet<bool>(
    context: context,
    isScrollControlled: true,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(26)),
    ),
    builder: (_) => _FeedbackSheet(stars),
  );
  if (sent == true && context.mounted) {
    showNote(context, 'Thank you! We read every answer.');
  }
  return sent == true;
}

class _FeedbackSheet extends StatefulWidget {
  final int stars;
  const _FeedbackSheet(this.stars);

  @override
  State<_FeedbackSheet> createState() => _FeedbackSheetState();
}

class _FeedbackSheetState extends State<_FeedbackSheet> {
  late int _stars = widget.stars;
  final _message = TextEditingController();
  bool _busy = false;
  String? _problem;

  @override
  void dispose() {
    _message.dispose();
    super.dispose();
  }

  Future<void> _send() async {
    if (_busy) return;
    if (_stars == 0) {
      setState(() => _problem = 'Tap a star first.');
      return;
    }
    setState(() {
      _busy = true;
      _problem = null;
    });
    try {
      if (!await NetworkGuard.hasInternet) {
        _problem = 'You\'re not connected to the internet.';
        return;
      }
      await AppFeedback.send(_stars, _message.text.trim());
      if (mounted) Navigator.pop(context, true);
    } catch (e) {
      debugPrint('APP FEEDBACK ERROR: $e');
      _problem = 'Couldn\'t send that. Please try again.';
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) => SafeArea(
        top: false,
        left: false,
        right: false,
        child: SingleChildScrollView(
          padding: EdgeInsets.fromLTRB(
              22, 26, 22, 16 + MediaQuery.viewInsetsOf(context).bottom),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text('How do you like Deer Bookclub?',
                  style: GoogleFonts.breeSerif(
                      fontSize: 24, height: 1.2, color: context.colors.text)),
              const SizedBox(height: 6),
              Text('Only our team sees your answer.',
                  style: GoogleFonts.figtree(
                      fontSize: 15, color: context.colors.textSoft)),
              const SizedBox(height: 10),
              Center(
                child: _Stars(
                  picked: _stars,
                  size: 40,
                  onPick: (n) => setState(() => _stars = n),
                ),
              ),
              const SizedBox(height: 10),
              CustomTextareaField(
                label: 'What should we keep, or make better? (optional)',
                maxLength: 500,
                height: 130,
                controller: _message,
              ),
              if (_problem != null)
                Padding(
                  padding: const EdgeInsets.only(top: 8),
                  child: Text(_problem!,
                      style: GoogleFonts.figtree(
                          fontSize: 14, color: context.colors.error)),
                ),
              const SizedBox(height: 16),
              AnimatedGradientButton(
                label: _busy ? 'Sending...' : 'Send',
                onPressed: _send,
              ),
            ],
          ),
        ),
      );
}

/// The question on the home page. Takes no room when it isn't time to ask, and
/// stays away for months once it is answered or closed.
class AppFeedbackCard extends StatefulWidget {
  const AppFeedbackCard({super.key});

  @override
  State<AppFeedbackCard> createState() => _AppFeedbackCardState();
}

class _AppFeedbackCardState extends State<AppFeedbackCard> {
  bool _ask = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      final ask = await AppFeedback.shouldAsk();
      if (mounted && ask) setState(() => _ask = true);
    } catch (_) {
      // not worth telling anyone about: we ask another day
    }
  }

  Future<void> _close() async {
    setState(() => _ask = false);
    await AppFeedback.dontAskAgain();
  }

  Future<void> _pick(int stars) async {
    if (await showAppFeedback(context, stars: stars) && mounted) await _close();
  }

  @override
  Widget build(BuildContext context) {
    if (!_ask) return const SizedBox.shrink();
    return Container(
      margin: const EdgeInsets.only(bottom: 14),
      padding: const EdgeInsets.fromLTRB(18, 6, 6, 8),
      decoration: BoxDecoration(
        color: context.colors.pinkTint,
        border: Border.all(color: context.colors.pinkTintBorder),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Column(
        children: [
          Row(
            children: [
              Expanded(
                child: Text('How do you like Deer Bookclub?',
                    style: GoogleFonts.breeSerif(
                        fontSize: 16, color: context.colors.text)),
              ),
              IconButton(
                tooltip: 'Close',
                onPressed: _close,
                icon: Icon(Icons.close_rounded,
                    size: 20, color: context.colors.textSoft),
              ),
            ],
          ),
          _Stars(picked: 0, size: 32, onPick: _pick),
        ],
      ),
    );
  }
}
