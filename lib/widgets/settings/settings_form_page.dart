import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:supabase_flutter/supabase_flutter.dart' show PostgrestException;
import 'package:deer_bookclub_app/services/network_guard.dart';
import 'package:deer_bookclub_app/widgets/buttons/animated_gradient_button.dart';
import 'package:deer_bookclub_app/widgets/buttons/pressable_text_button.dart';
import 'package:deer_bookclub_app/widgets/layout/step_page.dart';
import 'package:deer_bookclub_app/widgets/theme/app_colors.dart';

/// Thrown by onSave to show [message] instead of the usual one, or nothing
/// when the page itself already says what is wrong.
class SettingsProblem implements Exception {
  final String? message;
  const SettingsProblem([this.message]);
}

/// A settings page that looks like an onboarding step, with a Save button that
/// wakes up once something changed. Closes with true after saving, and asks
/// before throwing away changes that were not saved.
class SettingsFormPage extends StatefulWidget {
  final String title;
  final String subtitle;
  final bool changed;
  final bool valid;
  final Future<void> Function() onSave;
  final List<Widget> children;

  const SettingsFormPage({
    super.key,
    required this.title,
    required this.subtitle,
    required this.changed,
    this.valid = true,
    required this.onSave,
    required this.children,
  });

  @override
  State<SettingsFormPage> createState() => _SettingsFormPageState();
}

class _SettingsFormPageState extends State<SettingsFormPage> {
  bool _busy = false;

  Future<void> _save() async {
    if (_busy) return;
    FocusScope.of(context).unfocus();
    setState(() => _busy = true);
    try {
      if (!await NetworkGuard.ensureOnline(context) || !mounted) return;
      await widget.onSave();
      if (!mounted) return;
      showNote(context, 'Saved.');
      Navigator.pop(context, true);
    } catch (e) {
      debugPrint('SETTINGS SAVE ERROR: $e');
      if (!mounted) return;
      final note = switch (e) {
        SettingsProblem(:final message) => message,
        PostgrestException(:final message)
            when message.contains('blocked_words') =>
          'Some of those words aren\'t allowed. Please change them.',
        _ => 'Couldn\'t save that. Please try again.',
      };
      if (note != null) showNote(context, note);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _askToLeave() async {
    FocusScope.of(context).unfocus();
    final leave = await showDiscardSheet(context);
    if (leave == true && mounted) Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) => PopScope(
        canPop: !widget.changed,
        onPopInvokedWithResult: (popped, _) {
          if (!popped && !_busy) _askToLeave();
        },
        child: StepPage(
          title: widget.title,
          subtitle: widget.subtitle,
          buttonLabel: 'Save',
          busy: _busy,
          onButton: widget.changed && widget.valid ? _save : null,
          children: widget.children,
        ),
      );
}

/// true = leave without saving.
Future<bool?> showDiscardSheet(BuildContext context) => showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(26)),
      ),
      builder: (context) => SafeArea(
        top: false,
        left: false,
        right: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(22, 26, 22, 8),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Leave without saving?',
                  style: GoogleFonts.breeSerif(fontSize: 24, height: 1.2)),
              const SizedBox(height: 8),
              Text('The changes you made on this page will be lost.',
                  style: GoogleFonts.figtree(
                      fontSize: 15,
                      height: 1.45,
                      color: context.colors.textSoft)),
              const SizedBox(height: 22),
              AnimatedGradientButton(
                label: 'Keep editing',
                onPressed: () => Navigator.pop(context, false),
              ),
              Center(
                child: PressableTextButton(
                  label: 'Leave without saving',
                  onPressed: () => Navigator.pop(context, true),
                ),
              ),
            ],
          ),
        ),
      ),
    );
