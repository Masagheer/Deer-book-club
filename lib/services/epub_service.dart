import 'dart:io';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/foundation.dart';
import 'package:path/path.dart' as path;
import 'package:path_provider/path_provider.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:deer_bookclub_app/screens/epub/reader/copies/epub_check.dart';
import 'package:deer_bookclub_app/screens/epub/reader/services/epub_loader.dart';
import 'package:uuid/uuid.dart';
import '../models/book.dart';
import 'epub_metadata.dart';

class EpubService {
  /// Adds the club's next book. [copyUrl] is where members can get the same
  /// one; [shared] gives them this file instead, which has to be allowed:
  /// they confirmed it, or [withPass] they may share anything. Throws an
  /// EpubProblem when the file can't be used.
  Future<Book> uploadBookToBookclub({
    required String bookclubId,
    required String epubPath,
    String? copyUrl,
    bool shared = false,
    bool withPass = false,
  }) async {
    final supabase = Supabase.instance.client;

    try {
      debugPrint('📚 BOOKCLUB UPLOAD: reading EPUB metadata...');
      final map = await EpubCheck.mapOf(epubPath); // first: it says what's wrong
      final book = await readEpubMetadata(epubPath);

      // Generate ID for this book.
      final bookId = const Uuid().v4();

      final epubStoragePath = '$bookclubId/$bookId/book.epub';
      final coverStoragePath = '$bookclubId/$bookId/cover.jpg';
      final cover = book.coverJpg;

      // The book and its cover upload side by side.
      debugPrint('☁️ Uploading EPUB and cover to $bookclubId/$bookId');
      await Future.wait([
        supabase.storage.from('bookclub-epubs').upload(
              epubStoragePath,
              File(epubPath),
              fileOptions: const FileOptions(upsert: false),
            ),
        if (cover != null)
          supabase.storage.from('bookclub-book-covers').uploadBinary(
                coverStoragePath,
                cover,
                fileOptions: const FileOptions(
                  contentType: 'image/jpeg',
                  cacheControl: '604800', // a week: a new cover gets a new URL
                  upsert: false,
                ),
              ),
      ]);

      final coverUrl = cover == null
          ? null
          : supabase.storage
              .from('bookclub-book-covers')
              .getPublicUrl(coverStoragePath);

      // -----------------------------
      // DATABASE
      // -----------------------------

      debugPrint('💾 Saving book metadata...');

      final savedBook = await supabase
          .rpc(withPass ? 'add_club_document' : 'add_club_book', params: {
        'p_id': bookId,
        'p_club': bookclubId,
        'p_title': book.title,
        'p_author': book.author,
        'p_cover_url': coverUrl,
        'p_epub_path': epubStoragePath,
        'p_chapters': book.chapterCount,
        if (!withPass) 'p_copy_url': copyUrl,
        'p_map': map.toJson(),
        if (shared && !withPass) 'p_shared': true,
      }) as Map;

      debugPrint('✅ BOOKCLUB BOOK SAVED: $bookId');

      // Keep a copy where the reader looks for it, so opening the book now
      // doesn't download the file that was just uploaded.
      final localPath = await _keepForReader(bookId, epubPath);

      return Book(
        path: localPath,
        title: savedBook['title'] as String,
        author: savedBook['author'] as String,
        coverPath: null,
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

  /// The same place EpubLoader saves a downloaded club book.
  Future<String> _keepForReader(String bookId, String epubPath) async {
    try {
      final dir = await getApplicationDocumentsDirectory();
      final target = File(path.join(dir.path, 'deerbooks', '$bookId.epub'));
      await target.parent.create(recursive: true);
      final kept = await File(epubPath).copy(target.path);
      await EpubLoader.setAllowed(bookId, true);
      return kept.path;
    } catch (e) {
      debugPrint('LOCAL COPY ERROR: $e'); // the reader downloads it instead
      return '';
    }
  }
}
