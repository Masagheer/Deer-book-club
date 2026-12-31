import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import 'package:deer_bookclub_app/screens/epub/reader/copies/epub_check.dart';
import 'package:deer_bookclub_app/services/pdf/pdf_to_epub.dart';
import 'package:deer_bookclub_app/widgets/theme/app_colors.dart';

/// Lets someone choose an EPUB or a PDF and gives back the path of an EPUB. A
/// PDF is turned into one first. Null when they change their mind; throws an
/// EpubProblem when the PDF can't be used.
Future<String?> pickBookFile(BuildContext context) async {
  final result = await FilePicker.pickFiles(
    type: FileType.custom,
    allowedExtensions: ['epub', 'pdf'],
  );
  final path = result?.files.single.path;
  if (path == null || !PdfToEpub.isPdf(path)) return path;
  return context.mounted ? convertPdf(context, path) : null;
}

/// Shows how far it is, with a way out.
Future<String?> convertPdf(BuildContext context, String path) async {
  final answer = await showDialog<Object>(
    context: context,
    barrierDismissible: false,
    builder: (_) => _ConvertingDialog(path),
  );
  if (answer is EpubProblem) throw answer;
  return answer as String?;
}

class _ConvertingDialog extends StatefulWidget {
  final String path;
  const _ConvertingDialog(this.path);

  @override
  State<_ConvertingDialog> createState() => _ConvertingDialogState();
}

class _ConvertingDialogState extends State<_ConvertingDialog> {
  final _pdf = PdfToEpub();
  bool _done = false;

  @override
  void initState() {
    super.initState();
    _convert();
  }

  Future<void> _convert() async {
    Object? answer;
    try {
      answer = await _pdf.convert(widget.path);
    } on EpubProblem catch (e) {
      answer = e;
    } catch (e) {
      debugPrint('PDF TO EPUB ERROR: $e');
      answer = const EpubProblem('Couldn\'t turn that PDF into an EPUB.');
    }
    _done = true;
    if (mounted) Navigator.pop(context, answer);
  }

  @override
  void dispose() {
    if (!_done) _pdf.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return PopScope(
      canPop: false, // it closes when the work has stopped
      onPopInvokedWithResult: (popped, _) {
        if (!popped) _pdf.cancel();
      },
      child: AlertDialog(
        title: Text('Turning your PDF into an EPUB',
            style: GoogleFonts.breeSerif(fontSize: 20)),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'So the words fit your screen and you can comment on them. Only '
              'the text comes along, not the pictures.',
              style: GoogleFonts.figtree(
                  fontSize: 14, height: 1.4, color: colors.textSoft),
            ),
            const SizedBox(height: 18),
            ValueListenableBuilder(
              valueListenable: _pdf.progress,
              builder: (_, done, _) => TweenAnimationBuilder(
                tween: Tween<double>(begin: 0, end: done),
                duration: const Duration(milliseconds: 250),
                builder: (_, value, _) => ClipRRect(
                  borderRadius: BorderRadius.circular(4),
                  child: LinearProgressIndicator(
                    value: value,
                    minHeight: 8,
                    color: colors.accent,
                    backgroundColor: colors.track,
                    semanticsLabel: 'Turning your PDF into an EPUB',
                  ),
                ),
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: _pdf.cancel,
            child: Text('Cancel',
                style: GoogleFonts.figtree(
                    fontWeight: FontWeight.w600, color: colors.accent)),
          ),
        ],
      ),
    );
  }
}
