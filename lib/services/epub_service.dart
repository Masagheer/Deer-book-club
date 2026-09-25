import 'dart:io';
import 'dart:typed_data';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/foundation.dart';
import 'package:path/path.dart' as path;
import 'package:path_provider/path_provider.dart';
import 'package:epubx/epubx.dart' as epubx;
import 'package:image/image.dart' as img;
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:uuid/uuid.dart';
import '../models/book.dart';

class EpubService {
  Future<Book> uploadBookToBookclub({
    required String bookclubId,
    required String epubPath,
  }) async {
    final supabase = Supabase.instance.client;

    final savedPath = await saveEpubLocally(epubPath);
    final book = await loadBookMetadata(savedPath);

    try {
      debugPrint('📚 BOOKCLUB UPLOAD: reading EPUB metadata...');

      // Read EPUB without saving it to the user's Library.
      final bytes = await File(epubPath).readAsBytes();
      final epub = await epubx.EpubReader.readBook(bytes);

      final title = epub.Title ?? 'Unknown Title';
      final author = epub.Author ?? 'Unknown Author';
      // final description = epub.Description ?? 'unknown Description';
      final chapters = epub.Chapters ?? [];
      final chaptersCount = chapters.length;
      final pages = extractPageCount(epub);
      await inspectEpubForPages(epubPath);

      debugPrint('📖 TITLE: $title');
      debugPrint('✍️ AUTHOR: $author');
      // debugPrint('📝 DESCRIPTION: $description');
      debugPrint('📝 CHAPTERS: $chapters');
      debugPrint('📝 CHAPTERS COUNT: $chaptersCount');
      debugPrint('📝 PAGES COUNT: $pages');
      debugPrint('📚 EPUB CONTENT: ${epub.Content}');
      debugPrint('🧭 EPUB SCHEMA: ${epub.Schema}');
      debugPrint(
        '🧭 NAVIGATION: ${epub.Schema?.Navigation}',
      );
      debugPrint(
        '📄 HTML FILE COUNT: ${epub.Content?.Html?.length}',
      );

      // Generate ID for this book.
      final bookId = const Uuid().v4();

      // -----------------------------
      // EPUB STORAGE
      // -----------------------------

      final epubStoragePath =
          '$bookclubId/$bookId/book.epub';

      debugPrint('☁️ Uploading EPUB...');
      debugPrint('   $epubStoragePath');

      await supabase.storage
          .from('bookclub-epubs')
          .upload(
            epubStoragePath,
            File(epubPath),
            fileOptions: const FileOptions(
              upsert: false,
            ),
          );

      debugPrint('✅ EPUB uploaded');

      // -----------------------------
      // COVER STORAGE
      // -----------------------------

      String? coverUrl;

      if (epub.CoverImage != null) {
        final coverStoragePath =
            '$bookclubId/$bookId/cover.jpg';

        final coverBytes = Uint8List.fromList(
          img.encodeJpg(epub.CoverImage!),
        );

        debugPrint('🖼️ Uploading cover...');
        debugPrint('   $coverStoragePath');

        await supabase.storage
            .from('bookclub-book-covers')
            .uploadBinary(
              coverStoragePath,
              coverBytes,
              fileOptions: const FileOptions(
                contentType: 'image/jpeg',
                upsert: false,
              ),
            );

        debugPrint('✅ Cover uploaded');

        coverUrl = supabase.storage
            .from('bookclub-book-covers')
            .getPublicUrl(coverStoragePath);

        debugPrint('🔗 COVER URL: $coverUrl');
      }

      // -----------------------------
      // DATABASE
      // -----------------------------

      debugPrint('💾 Saving book metadata...');

      final savedBook = await supabase
          .from('bookclub_books')
          .insert({
            'id': bookId,
            'bookclub_id': bookclubId,
            'title': title,
            'author': author,
            'cover_url': coverUrl,
            'epub_path': epubStoragePath,
            'chapter_count': chaptersCount,
            // 'page_count': pageCount,
          })
          .select()
          .single();

      debugPrint('✅ BOOKCLUB BOOK SAVED');
      debugPrint('   ID: $bookId');
      debugPrint('   TITLE: $title');
      debugPrint('   AUTHOR: $author');
      debugPrint('   COVER: $coverUrl');
      debugPrint('   EPUB: $epubStoragePath');
      debugPrint('   CHAPTERS COUNT: $chaptersCount');

      return Book(
        path: book.path,
        title: savedBook['title'] as String,
        author: savedBook['author'] as String,
        coverPath: book.coverPath,
        id: savedBook['id'] as String,
        bookclubId: savedBook['bookclub_id'] as String,
        coverUrl: savedBook['cover_url'] as String?,
        epubPath: savedBook['epub_path'] as String,
        chapterCount: savedBook['chapter_count'] as int?,
        startedAt: savedBook['created_at'] as String?,
      );
    } catch (e, stackTrace) {
      debugPrint('❌ BOOKCLUB UPLOAD ERROR: $e');
      debugPrint('$stackTrace');

      rethrow;
    }
  }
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

int? extractPageCount(epubx.EpubBook epub) {
  try {
    final navigation = epub.Schema?.Navigation;

    if (navigation == null) {
      debugPrint('📄 No EPUB navigation found.');
      return null;
    }

    final pageList = navigation.PageList;

    if (pageList == null) {
      debugPrint('📄 EPUB has no PageList.');
      return null;
    }

    debugPrint('📄 PAGE LIST FOUND: $pageList');

    return null;
  } catch (e, stackTrace) {
    debugPrint('❌ PAGE LIST ERROR: $e');
    debugPrint('$stackTrace');
    return null;
  }
}

Future<void> inspectEpubForPages(String epubPath) async {
  try {
    final bytes = await File(epubPath).readAsBytes();

    final epub = await epubx.EpubReader.readBook(bytes);

    debugPrint('🔍 ===== EPUB PAGE INSPECTION =====');

    final htmlFiles = epub.Content?.Html;

    if (htmlFiles == null || htmlFiles.isEmpty) {
      debugPrint('❌ No HTML files found.');
      return;
    }

    for (final entry in htmlFiles.entries) {
      final fileName = entry.key;
      final content = entry.value.Content;

      if (content == null) continue;

      // Look for anything that might represent printed pages.
      final matches = RegExp(
        r'(pagebreak|page-break|page_break|'
        r'doc-pagebreak|page-list|'
        r'page[0-9]+|'
        r'epub:type\s*=\s*["'']page["'']|'
        r'epub:type\s*=\s*["'']pagebreak["''])',
        caseSensitive: false,
      ).allMatches(content);

      if (matches.isNotEmpty) {
        debugPrint(
          '📄 $fileName → ${matches.length} possible page markers',
        );
      }
    }

    debugPrint('🔍 ===== END PAGE INSPECTION =====');
  } catch (e, stackTrace) {
    debugPrint('❌ EPUB PAGE INSPECTION ERROR: $e');
    debugPrint('$stackTrace');
  }
}