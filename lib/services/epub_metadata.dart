import 'dart:io';
import 'dart:isolate';
import 'dart:typed_data';

import 'package:image/image.dart' as img;

import 'epub_file.dart';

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
  final book = EpubFile.read(await File(path).readAsBytes());
  final cover = _decode(book.cover);
  return EpubMetadata(
    title: book.title.trim().isEmpty ? 'Unknown Title' : book.title,
    author: book.author.trim().isEmpty ? 'Unknown Author' : book.author,
    chapterCount: book.contents.length,
    coverJpg: cover == null ? null : compressCover(cover),
  );
}

img.Image? _decode(Uint8List? picture) {
  if (picture == null) return null;
  try {
    return img.decodeImage(picture);
  } catch (_) {
    return null; // a damaged cover shouldn't stop the book
  }
}

Uint8List compressCover(img.Image cover) {
  final small = cover.width > _coverWidth
      ? img.copyResize(cover,
          width: _coverWidth, interpolation: img.Interpolation.average)
      : cover;
  return Uint8List.fromList(img.encodeJpg(small, quality: 82));
}
