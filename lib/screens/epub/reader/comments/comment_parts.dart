import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import '../models/reader_settings.dart';

// Small things that the comments and the chat share.

String commentAgo(DateTime d) {
  final diff = DateTime.now().difference(d);
  if (diff.inMinutes < 1) return 'just now';
  if (diff.inMinutes < 60) return '${diff.inMinutes}m ago';
  if (diff.inHours < 24) return '${diff.inHours}h ago';
  if (diff.inDays < 30) return '${diff.inDays}d ago';
  if (diff.inDays < 365) return '${diff.inDays ~/ 30} months ago';
  return '${diff.inDays ~/ 365}y ago';
}

Future<bool> confirmDelete(
  BuildContext context,
  ReaderPalette p, {
  required String title,
  required String message,
}) async {
  return await showDialog<bool>(
        context: context,
        builder: (ctx) => AlertDialog(
          backgroundColor: p.bar,
          title: Text(title, style: GoogleFonts.figtree(color: p.text)),
          content: Text(
            message,
            style: GoogleFonts.figtree(color: p.text.withOpacity(0.8)),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: Text('Cancel', style: GoogleFonts.figtree(color: p.text)),
            ),
            TextButton(
              onPressed: () => Navigator.pop(ctx, true),
              child: Text(
                'Delete',
                style: GoogleFonts.figtree(color: p.accent(context)),
              ),
            ),
          ],
        ),
      ) ??
      false;
}

/// The passage a conversation is about.
class CommentQuote extends StatelessWidget {
  final String quote;
  final ReaderPalette palette;
  final EdgeInsets margin;
  const CommentQuote({
    super.key,
    required this.quote,
    required this.palette,
    this.margin = EdgeInsets.zero,
  });

  @override
  Widget build(BuildContext context) {
    final p = palette;
    return Container(
      width: double.infinity,
      margin: margin,
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: p.accent(context).withOpacity(0.14),
        borderRadius: BorderRadius.circular(10),
        border: Border(left: BorderSide(color: p.accent(context), width: 3)),
      ),
      child: Text(
        quote,
        maxLines: 4,
        overflow: TextOverflow.ellipsis,
        style: GoogleFonts.breeSerif(fontSize: 14, height: 1.4, color: p.text),
      ),
    );
  }
}
