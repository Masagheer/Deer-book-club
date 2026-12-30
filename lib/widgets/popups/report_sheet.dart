import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import 'package:deer_bookclub_app/services/network_guard.dart';
import 'package:deer_bookclub_app/services/safety_service.dart';
import 'package:deer_bookclub_app/widgets/buttons/gradient_button.dart';
import 'package:deer_bookclub_app/widgets/theme/app_colors.dart';
import 'package:deer_bookclub_app/widgets/theme/brand_colors.dart';

const _sheetShape = RoundedRectangleBorder(
  borderRadius: BorderRadius.vertical(top: Radius.circular(26)),
);

void _note(BuildContext context, String text) =>
    ScaffoldMessenger.maybeOf(context)
      ?..clearSnackBars()
      ..showSnackBar(SnackBar(content: Text(text)));

/// The "..." menu for something another person made. Returns true when they
/// were blocked, so the page can drop what it is showing.
Future<bool> showSafetyMenu(
  BuildContext context, {
  required ReportKind kind,
  required String id,
  String? userId,
  String? username,
}) async {
  final name = username == null || username.isEmpty ? 'this person' : '@$username';
  final what = switch (kind) {
    ReportKind.comment => 'Report comment',
    ReportKind.user => 'Report $name',
    ReportKind.bookclub => 'Report bookclub',
  };

  Widget tile(BuildContext ctx, IconData icon, String label, String value) =>
      ListTile(
        leading: Icon(icon, color: ctx.colors.accentDeep),
        title: Text(label, style: GoogleFonts.figtree(fontSize: 15)),
        onTap: () => Navigator.pop(ctx, value),
      );

  final choice = await showModalBottomSheet<String>(
    context: context,
    shape: _sheetShape,
    builder: (ctx) => SafeArea(
      left: false,
      right: false,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 12),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            tile(ctx, Icons.flag_outlined, what, 'report'),
            if (userId != null && userId.isNotEmpty)
              tile(ctx, Icons.block_rounded, 'Block $name', 'block'),
          ],
        ),
      ),
    ),
  );
  if (choice == null || !context.mounted) return false;

  if (choice == 'report') {
    await showReportSheet(context, kind: kind, id: id);
    return false;
  }
  return confirmBlock(context, userId: userId!, name: name);
}

Future<bool> confirmBlock(
  BuildContext context, {
  required String userId,
  required String name,
}) async {
  final sure = await showDialog<bool>(
    context: context,
    builder: (ctx) => AlertDialog(
      backgroundColor: ctx.colors.sheet,
      title: Text('Block $name?', style: GoogleFonts.breeSerif(fontSize: 21)),
      content: Text(
        'You won\'t see their comments or get notifications from them. They '
        'aren\'t told. You can unblock them in Account Settings.',
        style: GoogleFonts.figtree(fontSize: 14, height: 1.4),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(ctx, false),
          child: Text('Cancel', style: GoogleFonts.figtree(color: ctx.colors.text)),
        ),
        TextButton(
          onPressed: () => Navigator.pop(ctx, true),
          child: Text('Block',
              style: GoogleFonts.figtree(
                  color: ctx.colors.accent, fontWeight: FontWeight.w700)),
        ),
      ],
    ),
  );
  if (sure != true || !context.mounted) return false;
  if (!await NetworkGuard.ensureOnline(context)) return false;

  try {
    await SafetyService.block(userId);
    if (context.mounted) _note(context, 'Blocked.');
    return true;
  } catch (e) {
    debugPrint('BLOCK ERROR: $e');
    if (context.mounted) _note(context, 'Couldn\'t block them. Please try again.');
    return false;
  }
}

Future<void> showReportSheet(
  BuildContext context, {
  required ReportKind kind,
  required String id,
}) async {
  final sent = await showModalBottomSheet<bool>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    shape: _sheetShape,
    builder: (_) => _ReportSheet(kind: kind, id: id),
  );
  if (sent == true && context.mounted) {
    _note(context, 'Thanks. We\'ll look into it.');
  }
}

class _ReportSheet extends StatefulWidget {
  final ReportKind kind;
  final String id;
  const _ReportSheet({required this.kind, required this.id});

  @override
  State<_ReportSheet> createState() => _ReportSheetState();
}

class _ReportSheetState extends State<_ReportSheet> {
  final _details = TextEditingController();
  String? _reason;
  String? _error;
  bool _busy = false;

  @override
  void dispose() {
    _details.dispose();
    super.dispose();
  }

  Future<void> _send() async {
    if (_busy) return;
    final reason = _reason;
    if (reason == null) {
      setState(() => _error = 'Pick a reason first.');
      return;
    }
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await SafetyService.report(
        kind: widget.kind,
        id: widget.id,
        reason: reason,
        details: _details.text,
      );
      if (mounted) Navigator.pop(context, true);
    } catch (e) {
      debugPrint('REPORT ERROR: $e');
      if (!mounted) return;
      setState(() {
        _busy = false;
        _error = e.toString().contains('too_many_reports')
            ? 'You\'ve sent a lot of reports today. Please try again tomorrow.'
            : 'Couldn\'t send it. Check your connection and try again.';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(24, 22, 24, 24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('What\'s wrong?', style: GoogleFonts.breeSerif(fontSize: 24)),
            const SizedBox(height: 4),
            Text(
              'Only we see your report. The other person isn\'t told.',
              style: GoogleFonts.figtree(fontSize: 14, color: context.colors.textHint),
            ),
            const SizedBox(height: 10),
            for (final r in SafetyService.reasons)
              InkWell(
                onTap: () => setState(() {
                  _reason = r;
                  _error = null;
                }),
                child: Padding(
                  padding: const EdgeInsets.symmetric(vertical: 11),
                  child: Row(
                    children: [
                      Icon(
                        _reason == r
                            ? Icons.radio_button_checked
                            : Icons.radio_button_off,
                        size: 21,
                        color: _reason == r
                            ? context.colors.accent
                            : context.colors.textHint,
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Text(r, style: GoogleFonts.figtree(fontSize: 15)),
                      ),
                    ],
                  ),
                ),
              ),
            const SizedBox(height: 8),
            TextField(
              controller: _details,
              minLines: 2,
              maxLines: 4,
              maxLength: 500,
              cursorColor: kBrandPink,
              style: GoogleFonts.figtree(fontSize: 14),
              decoration: InputDecoration(
                hintText: 'Anything else we should know? (optional)',
                hintStyle: GoogleFonts.figtree(fontSize: 14, color: context.colors.textHint),
                filled: true,
                fillColor: context.colors.paleFill,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: BorderSide.none,
                ),
              ),
            ),
            if (_error != null)
              Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: Text(_error!,
                    style: GoogleFonts.figtree(fontSize: 13, color: context.colors.error)),
              ),
            GradientButton(
              label: _busy ? 'Sending...' : 'Send report',
              onPressed: _send,
            ),
          ],
        ),
      ),
    );
  }
}
