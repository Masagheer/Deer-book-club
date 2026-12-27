import 'dart:io';
import 'dart:isolate';
import 'dart:typed_data';

import 'package:epubx/epubx.dart' as epubx;
import 'package:image/image.dart' as img;

/// What the app needs to know about an epub before adding it to a shelf.
class EpubMetadata {
  final String title;
  final String author;
  final int chapterCount;

  /// The cover, ready to save or upload. Null when the book has none.
  final Uint8List? coverJpg;

  const EpubMetadata({
    required this.title,
    required this.author,
    required this.chapterCount,
    this.coverJpg,
  });
}

/// Covers are shown at most this wide, so bigger ones only cost loading time.
const _coverWidth = 800;

/// Reads the title, author and cover away from the UI, because unpacking a
/// whole book takes seconds and would freeze the screen.
Future<EpubMetadata> readEpubMetadata(String path) =>
    Isolate.run(() => _read(path));

Future<EpubMetadata> _read(String path) async {
  final book = await epubx.EpubReader.readBook(await File(path).readAsBytes());
  final cover = book.CoverImage;
  return EpubMetadata(
    title: book.Title ?? 'Unknown Title',
    author: book.Author ?? 'Unknown Author',
    chapterCount: book.Chapters?.length ?? 0,
    coverJpg: cover == null ? null : compressCover(cover),
  );
}

Uint8List compressCover(img.Image cover) {
  final small = cover.width > _coverWidth
      ? img.copyResize(cover,
          width: _coverWidth, interpolation: img.Interpolation.average)
      : cover;
  return Uint8List.fromList(img.encodeJpg(small, quality: 82));
}
