import 'dart:io';

import 'package:flutter/material.dart';

import 'package:deer_bookclub_app/services/image_cache.dart';

import '../models/reader_settings.dart';
import 'comment_models.dart';

/// The picture, GIF or sticker of a comment. Tapping it shows it large.
class CommentMedia extends StatelessWidget {
  final ReaderComment comment;
  final ReaderPalette palette;
  const CommentMedia({super.key, required this.comment, required this.palette});

  static void _viewImage(BuildContext context, String url) {
    showDialog(
      context: context,
      builder: (ctx) => Dialog.fullscreen(
        backgroundColor: Colors.black,
        child: Stack(
          children: [
            Positioned.fill(
              child: InteractiveViewer(
                minScale: 1,
                maxScale: 5,
                child: Center(
                  child: Image(
                    image: url.startsWith('http')
                        ? netImage(url, width: null)
                        : FileImage(File(url)),
                    fit: BoxFit.contain,
                    errorBuilder: (_, __, ___) => const Icon(
                      Icons.broken_image_outlined,
                      color: Colors.white54,
                      size: 48,
                    ),
                  ),
                ),
              ),
            ),
            SafeArea(
              child: Align(
                alignment: Alignment.topRight,
                child: IconButton(
                  icon: const Icon(Icons.close, color: Colors.white),
                  onPressed: () => Navigator.pop(ctx),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final p = palette;
    final c = comment;
    if (!c.mediaUrl!.startsWith('http')) {
      final sticker = c.mediaType == 'sticker';
      return Padding(
        padding: const EdgeInsets.only(top: 6),
        child: GestureDetector(
          onTap: sticker ? null : () => _viewImage(context, c.mediaUrl!),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(sticker ? 0 : 12),
            child: Image.file(
              File(c.mediaUrl!),
              width: sticker ? 120 : 220,
              fit: sticker ? BoxFit.contain : BoxFit.cover,
              errorBuilder: (_, __, ___) => Container(
                width: 120,
                height: 80,
                color: p.track,
                child: Icon(Icons.broken_image_outlined, color: p.muted),
              ),
            ),
          ),
        ),
      );
    }
    final bool sticker = c.mediaType == 'sticker';
    final double w = sticker ? 120 : 220;

    return Padding(
      padding: const EdgeInsets.only(top: 6),
      child: GestureDetector(
        onTap: sticker ? null : () => _viewImage(context, c.mediaUrl!),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(sticker ? 0 : 12),
          child: ConstrainedBox(
            constraints: BoxConstraints(maxWidth: w, maxHeight: 260),
            child: Image(
              image: netImage(c.mediaUrl!, width: kCoverWidth),
              width: w,
              fit: sticker ? BoxFit.contain : BoxFit.cover,
              loadingBuilder: (context, child, progress) => progress == null
                  ? child
                  : Container(
                      width: w,
                      height: 120,
                      color: p.track.withOpacity(0.5),
                      child: Center(
                        child: SizedBox(
                          width: 20,
                          height: 20,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: p.accent(context),
                          ),
                        ),
                      ),
                    ),
              errorBuilder: (_, __, ___) => Container(
                width: w,
                height: 80,
                color: p.track,
                child: Icon(Icons.broken_image_outlined, color: p.muted),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
