import 'dart:io';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/foundation.dart';
import 'package:path/path.dart' as path;
import 'package:path_provider/path_provider.dart';
import 'package:epubx/epubx.dart' as epubx;
import 'package:image/image.dart' as img;

import '../models/book.dart';

class EpubService {
  /// Opens the file picker and lets the user choose an EPUB.
  Future<String?> pickEpubFile() async {
    final result = await FilePicker.pickFiles(
      type: FileType.custom,
      allowedExtensions: ['epub'],
    );

    if (result == null || result.files.single.path == null) {
      return null;
    }

    return result.files.single.path;
  }

  /// Copies an EPUB into the app's local Deer Books directory.
  Future<String> saveEpubLocally(String originalPath) async {
    final dir = await getApplicationDocumentsDirectory();

    final booksDirectory = Directory(
      path.join(dir.path, 'deerbooks'),
    );

    await booksDirectory.create(recursive: true);

    final fileName = path.basename(originalPath);
    final newPath = path.join(
      booksDirectory.path,
      fileName,
    );

    final newFile = await File(originalPath).copy(newPath);

    return newFile.path;
  }

  /// Reads an EPUB and extracts its metadata + cover.
  Future<Book> loadBookMetadata(String epubPath) async {
    final bytes = await File(epubPath).readAsBytes();

    final book = await epubx.EpubReader.readBook(bytes);

    String? coverPath;

    if (book.CoverImage != null) {
      final directory = await getApplicationDocumentsDirectory();

      final booksDirectory = Directory(
        path.join(directory.path, 'deerbooks'),
      );

      await booksDirectory.create(recursive: true);

      final fileName = path.basenameWithoutExtension(epubPath);

      final coverFile = File(
        path.join(
          booksDirectory.path,
          '${fileName}_cover.jpg',
        ),
      );

      final coverBytes = img.encodeJpg(book.CoverImage!);

      await coverFile.writeAsBytes(coverBytes);

      coverPath = coverFile.path;
    }

    return Book(
      path: epubPath,
      title: book.Title ?? 'Unknown Title',
      author: book.Author ?? 'Unknown Author',
      coverPath: coverPath,
    );
  }

  /// Complete EPUB import:
  /// pick → save locally → read metadata.
  Future<Book?> importEpub() async {
    try {
      final pickedPath = await pickEpubFile();

      if (pickedPath == null) {
        return null;
      }

      debugPrint('📖 EPUB selected: $pickedPath');

      final savedPath = await saveEpubLocally(pickedPath);

      debugPrint('📁 EPUB saved: $savedPath');

      final book = await loadBookMetadata(savedPath);

      debugPrint('📚 EPUB metadata loaded:');
      debugPrint('   TITLE: ${book.title}');
      debugPrint('   AUTHOR: ${book.author}');
      debugPrint('   COVER: ${book.coverPath}');

      return book;
    } catch (e, stackTrace) {
      debugPrint('❌ EPUB IMPORT ERROR: $e');
      debugPrint('$stackTrace');

      rethrow;
    }
  }
}