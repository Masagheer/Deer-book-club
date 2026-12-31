import 'dart:io';
import 'dart:isolate';
import 'dart:typed_data';

import 'package:archive/archive.dart';
import 'package:deer_bookclub_app/services/epub_file.dart';

import '../models/reader_models.dart';
import '../services/epub_parser.dart';
import 'text_map.dart';

/// Something is wrong with the EPUB someone picked. [message] is for them.
class EpubProblem implements Exception {
  final String message;
  const EpubProblem(this.message);
  @override
  String toString() => message;
}

/// A copy counts as the same book when it has this much of the club's text.
/// Shops differ by a few percent at most; another translation shares next to
/// nothing, and a shortened version misses large parts.
const kSameBook = 0.7;

class EpubCheck {
  /// The book as the reader shows it, lined up with the club's text. [club] is
  /// null when the file is the club's own.
  static Future<(ParsedBook, CopyMap)> open(Uint8List bytes, TextMap? club) =>
      Isolate.run(() async {
        final book = await EpubParser().parse(bytes);
        final text = bookText(book);
        return (
          book,
          club == null ? CopyMap.same(text) : CopyMap.align(club, text),
        );
      });

  /// Says in plain words why a book can't be read here, by throwing an
  /// EpubProblem. Does nothing when it can.
  static Future<void> canRead(String path) =>
      Isolate.run(() async => await _read(await File(path).readAsBytes()));

  /// Landmarks of the book someone is adding to a club.
  static Future<TextMap> mapOf(String path) => Isolate.run(() async {
        final (text, _, _) = await _read(await File(path).readAsBytes());
        final map = TextMap.of(text);
        if (map.isEmpty) throw const EpubProblem(_noText);
        return map;
      });

  /// Compares someone's own copy with the club's text, and says in plain words
  /// what is wrong when it isn't the same book.
  static Future<({String title, String author, CopyMap map})> compare(
    Uint8List bytes,
    TextMap club,
  ) =>
      Isolate.run(() async {
        final (text, title, author) = await _read(bytes);
        final map = CopyMap.align(club, text);
        if (map.match >= kSameBook) {
          return (title: title, author: author, map: map);
        }
        final name = title.isEmpty
            ? 'This file'
            : author.isEmpty
                ? 'This is "$title". It'
                : 'This is "$title" by $author. It';
        throw EpubProblem(map.match < 0.15
            ? '$name doesn\'t have the same text as the club\'s book. It can be '
                'a different book, or the same one in another translation.'
            : '$name has only part of the club\'s text. It can be a sample, a '
                'shortened version or a very different edition.');
      });

  static const _noText =
      'This EPUB has no text in it, only pictures, so it can\'t be read here.';

  static Future<(String text, String title, String author)> _read(
      Uint8List bytes) async {
    final Archive files;
    try {
      files = ZipDecoder().decodeBytes(bytes);
    } catch (_) {
      throw const EpubProblem('That file isn\'t an EPUB, or it is damaged.');
    }
    if (isLocked(files)) {
      throw const EpubProblem(
          'This copy is locked by the shop it came from (DRM), so only the '
          'shop\'s own app can open it. You need an EPUB without DRM.');
    }
    try {
      final info = EpubFile.read(bytes);
      final text = bookText(await EpubParser().parse(bytes));
      if (text.trim().isEmpty) throw const EpubProblem(_noText);
      return (text, info.title.trim(), info.author.trim());
    } on EpubProblem {
      rethrow;
    } catch (_) {
      throw const EpubProblem('That file isn\'t an EPUB, or it is damaged.');
    }
  }

  /// Fonts are often scrambled in books that open fine. Encrypted pages mean
  /// the text can't be read.
  static bool isLocked(Archive files) {
    for (final f in files.files) {
      if (f.name.toLowerCase() != 'meta-inf/encryption.xml') continue;
      final xml = String.fromCharCodes(f.content as List<int>);
      final parts = RegExp(r'<(?:\w+:)?EncryptedData\b.*?</(?:\w+:)?EncryptedData>',
              dotAll: true)
          .allMatches(xml)
          .map((m) => m.group(0)!);
      return parts.any((part) =>
          !part.contains('http://www.idpf.org/2008/embedding') &&
          !part.contains('http://ns.adobe.com/pdf/enc#RC') &&
          RegExp(r'''URI\s*=\s*["'][^"']+\.x?html?["']''', caseSensitive: false)
              .hasMatch(part));
    }
    return false;
  }
}
