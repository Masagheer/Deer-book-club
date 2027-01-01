import 'dart:convert';
import 'dart:io';
import 'dart:ui' show Rect;

import 'package:archive/archive_io.dart';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'package:path/path.dart' show relative;
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'package:deer_bookclub_app/models/book.dart';

import '../comments/comment_models.dart';
import '../copies/epub_check.dart';
import '../copies/own_copies.dart';
import '../copies/text_map.dart';
import '../services/epub_loader.dart';

class SavedCopyData {
  final List<CommentThread> threads;
  final Map<String, List<ReaderComment>> comments; // by thread id
  const SavedCopyData(this.threads, this.comments);
}

class PreparedSave {
  final Book book;
  final List<dynamic> export;
  final Set<String> urls; // pictures, GIFs and profile pictures to download
  final int? bytes; // best guess, null when unknown
  final bool withBook; // the club's file is saved too, not my own copy
  const PreparedSave(this.book, this.export, this.urls, this.bytes,
      {this.withBook = false});
}

class SavedBookInfo {
  final String id;
  final String title;
  final String author;
  final String? coverPath;
  final DateTime savedAt;
  final int bytes;
  const SavedBookInfo({
    required this.id,
    required this.title,
    required this.author,
    required this.coverPath,
    required this.savedAt,
    required this.bytes,
  });
}

/// The picked file isn't a copy of this book. [message] is for the reader.
class WrongCopyException implements Exception {
  final String message;
  const WrongCopyException(this.message);
  @override
  String toString() => message;
}

class SavedCopyService {
  static SupabaseClient get _db => Supabase.instance.client;

  static Future<Directory> _base() async {
    final dir = await getApplicationDocumentsDirectory();
    return Directory('${dir.path}/deerbooks');
  }

  static Future<Directory> _root(String bookId) async =>
      Directory('${(await _base()).path}/$bookId');

  /// Saved only counts once the manifest exists (it is written last).
  static Future<bool> isSaved(String bookId) async {
    final root = await _root(bookId);
    return File('${root.path}/manifest.json').exists();
  }

  /// True when saving also keeps the club's file: a shared book that this
  /// member has no copy of. Otherwise only the comments are new to them.
  static Future<bool> savesBook(String bookId) async =>
      await OwnCopies.find(bookId) == null &&
      (await BookAccess.of(bookId)).file == 'club';

  static String size(int bytes) {
    final mb = bytes / (1024 * 1024);
    return mb < 1
        ? '${(bytes / 1024).round()} KB'
        : '${mb.toStringAsFixed(mb < 10 ? 1 : 0)} MB';
  }

  // ---- step 1: look at what will be saved and how big it is ----

  static Future<PreparedSave> prepare(Book book) async {
    final raw =
        await _db.rpc('export_book_comments', params: {'p_book': book.id});
    final export = (raw as List?) ?? const [];

    final urls = <String>{};
    for (final t in export) {
      for (final c in (t['comments'] as List)) {
        for (final key in ['media_url', 'avatar_url']) {
          final u = c[key] as String?;
          if (u != null && u.startsWith('http')) urls.add(u);
        }
      }
    }

    int total = 0;
    bool known = true;
    bool withBook = false;

    // the epub
    try {
      final row = await _db
          .from('bookclub_books')
          .select('epub_path')
          .eq('id', book.id!)
          .maybeSingle();
      final path = row?['epub_path'] as String?;
      if (path == null || path.isEmpty) {
        throw Exception('The book file is no longer available.');
      }
      final own = await OwnCopies.find(book.id!);
      if (own != null) {
        total += own.bytes;
      } else {
        final access = (await BookAccess.of(book.id!)).file;
        if (access == 'own' && !await isSaved(book.id!)) {
          throw const NeedsOwnCopy();
        }
        withBook = access == 'club';
        final slash = path.lastIndexOf('/');
        final folder = slash == -1 ? '' : path.substring(0, slash);
        final name = path.substring(slash + 1);
        final files = await _db.storage
            .from('bookclub-epubs')
            .list(path: folder, searchOptions: SearchOptions(search: name));
        final match = files.where((f) => f.name == name).toList();
        final size = match.isEmpty ? null : match.first.metadata?['size'];
        if (size is num) {
          total += size.toInt();
        } else {
          known = false;
        }
      }
    } on NeedsOwnCopy {
      rethrow;
    } catch (e) {
      if (e.toString().contains('no longer available')) rethrow;
      known = false;
    }

    // pictures
    await Future.wait(urls.map((u) async {
      try {
        final r = await http.head(Uri.parse(u)).timeout(const Duration(seconds: 8));
        final len = int.tryParse(r.headers['content-length'] ?? '');
        if (len != null) {
          total += len;
        } else {
          known = false;
        }
      } catch (_) {
        known = false;
      }
    }));

    return PreparedSave(book, export, urls, known ? total : null,
        withBook: withBook);
  }

  // ---- step 2: save it ----

  static String _ext(String url) {
    final path = Uri.tryParse(url)?.path.toLowerCase() ?? '';
    for (final e in ['gif', 'png', 'webp', 'jpeg', 'jpg']) {
      if (path.endsWith('.$e')) return e;
    }
    return 'jpg';
  }

  /// [gone] means the server no longer has it, so trying again won't help.
  static Future<({Uint8List? bytes, bool gone})> _download(String url) async {
    for (var attempt = 0; attempt < 3; attempt++) {
      try {
        final r = await http
            .get(Uri.parse(url))
            .timeout(const Duration(seconds: 30));
        if (r.statusCode == 200 && r.bodyBytes.isNotEmpty) {
          return (bytes: r.bodyBytes, gone: false);
        }
        if (r.statusCode == 404 || r.statusCode == 400) {
          return (bytes: null, gone: true);
        }
      } catch (e) {
        debugPrint('SAVE PICTURE ERROR: $e');
      }
    }
    return (bytes: null, gone: false);
  }

  /// Returns how many pictures could not be saved. They are only on the server
  /// until the shared copy is deleted, so the reader has to know.
  ///
  /// Everything is written next to the old copy and swapped in at the end, so
  /// saving again can never lose a copy that was fine.
  static Future<int> save(
    PreparedSave p,
    void Function(double progress, String label) onProgress,
  ) async {
    final id = p.book.id!;
    final root = Directory('${(await _root(id)).path}.saving');
    if (await root.exists()) await root.delete(recursive: true);
    await root.create(recursive: true);
    var missing = 0;

    try {
      onProgress(0.02, 'Saving the book…');
      final epub = await EpubLoader.load(p.book);
      await File('${root.path}/book.epub').writeAsBytes(epub.bytes);
      try {
        final club =
            epub.club ?? await EpubCheck.mapOf('${root.path}/book.epub');
        await _mapIn(root).writeAsString(jsonEncode(club.toJson()));
      } on EpubProblem catch (e) {
        debugPrint('TEXT MAP ERROR: $e'); // only needed to share the comments
      }

      // pictures, GIFs and profile pictures
      await Directory('${root.path}/media').create();
      final saved = <String, String>{};
      final urls = p.urls.toList();
      for (int i = 0; i < urls.length; i++) {
        onProgress(0.1 + 0.8 * (i / (urls.isEmpty ? 1 : urls.length)),
            'Saving pictures ${i + 1} of ${urls.length}…');
        final r = await _download(urls[i]);
        final bytes = r.bytes;
        if (bytes == null) {
          if (!r.gone) missing++;
          continue;
        }
        final rel = 'media/$i.${_ext(urls[i])}';
        await File('${root.path}/$rel').writeAsBytes(bytes);
        saved[urls[i]] = rel;
      }

      // the cover, for the shelf
      onProgress(0.92, 'Saving the cover…');
      final coverUrl = p.book.coverUrl;
      if (coverUrl != null && coverUrl.startsWith('http')) {
        try {
          final r = await http
              .get(Uri.parse(coverUrl))
              .timeout(const Duration(seconds: 20));
          if (r.statusCode == 200) {
            await File('${root.path}/cover.jpg').writeAsBytes(r.bodyBytes);
          }
        } catch (_) {}
      }

      // comments, with every link swapped for the local file
      final copy = jsonDecode(jsonEncode(p.export)) as List;
      for (final t in copy) {
        for (final c in (t['comments'] as List)) {
          for (final key in ['media_url', 'avatar_url']) {
            final u = c[key] as String?;
            if (u != null && saved.containsKey(u)) c[key] = saved[u];
          }
        }
      }
      await File('${root.path}/comments.json').writeAsString(jsonEncode(copy));

      int bytes = 0;
      await for (final f in root.list(recursive: true)) {
        if (f is File) bytes += await f.length();
      }

      // written last: only now does it count as saved
      await File('${root.path}/manifest.json').writeAsString(jsonEncode({
        'version': 1,
        'book_id': id,
        'title': p.book.title,
        'author': p.book.author,
        'saved_at': DateTime.now().toIso8601String(),
        'bytes': bytes,
      }));
      await _swapIn(root, id);
      onProgress(1, 'Saved');
      return missing;
    } catch (e) {
      if (await root.exists()) await root.delete(recursive: true);
      rethrow;
    }
  }

  /// Landmarks of the club's text, so the comments fit whichever copy of the
  /// book is next to them.
  static File _mapIn(Directory root) => File('${root.path}/textmap.json');

  static Future<void> _swapIn(Directory fresh, String bookId) async {
    final root = await _root(bookId);
    if (await root.exists()) await root.delete(recursive: true);
    await fresh.rename(root.path);
    // the file kept while reading along is now a second copy of the same book
    await dropReadingFile(bookId);
  }

  /// The epub the reader keeps on the phone while the club is reading. Once the
  /// book is saved, or its shared copy is gone, it only takes up space.
  static Future<void> dropReadingFile(String bookId) async {
    final file = File('${(await _base()).path}/$bookId.epub');
    try {
      if (await file.exists()) await file.delete();
      await OwnCopies.remove(bookId);
    } catch (e) {
      debugPrint('DROP READING FILE ERROR: $e');
    }
  }

  // ---- step 3: pass it on to another member ----

  /// Hands the comments and pictures, as one zip file, to the phone's share
  /// sheet. Never the book: whoever gets it needs their own copy.
  /// [origin] is where the sheet points to on an iPad.
  static Future<void> share(String bookId, String title, {Rect? origin}) async {
    final root = await _root(bookId);
    final map = _mapIn(root);
    if (!await map.exists()) {
      final club = await EpubCheck.mapOf('${root.path}/book.epub');
      await map.writeAsString(jsonEncode(club.toJson()));
    }
    final name = title.replaceAll(RegExp(r'[^\w\s-]'), '').trim();
    final zip = File('${(await getTemporaryDirectory()).path}/'
        '${name.isEmpty ? 'Book' : name} - Deer Bookclub.zip');
    await compute(_zip, (root.path, zip.path));
    await Share.shareXFiles(
      [XFile(zip.path, mimeType: 'application/zip')],
      sharePositionOrigin: origin,
    );
  }

  static Future<void> _zip((String, String) paths) async {
    final encoder = ZipFileEncoder();
    encoder.create(paths.$2);
    final root = Directory(paths.$1);
    for (final f in root.listSync(recursive: true).whereType<File>()) {
      final name = relative(f.path, from: root.path).replaceAll('\\', '/');
      if (name == 'book.epub') continue;
      await encoder.addFile(f, name);
    }
    await encoder.close();
  }

  static final _member = RegExp(r'^(manifest\.json|comments\.json|textmap\.json|'
      r'cover\.jpg|media/\d+\.(gif|png|webp|jpeg|jpg))$');

  /// Opens what another member shared. Only a copy of [bookId] counts. The
  /// book itself comes from this phone: a copy that is already here, or
  /// [epubPath]. Throws NeedsOwnCopy when there is neither.
  static Future<void> receive(String bookId, String zipPath,
      {String? epubPath}) async {
    final fresh = Directory('${(await _root(bookId)).path}.saving');
    if (await fresh.exists()) await fresh.delete(recursive: true);
    await fresh.create(recursive: true);
    try {
      final input = InputFileStream(zipPath);
      try {
        final Archive archive;
        try {
          archive = ZipDecoder().decodeBuffer(input);
        } catch (_) {
          throw const WrongCopyException(
              'That file is not a saved bookclub book.');
        }
        for (final f in archive.files) {
          // only the files a saved copy has, so nothing lands anywhere else
          if (!f.isFile || !_member.hasMatch(f.name)) continue;
          final out = File('${fresh.path}/${f.name}');
          await out.parent.create(recursive: true);
          await out.writeAsBytes(f.content as List<int>);
        }
      } finally {
        await input.close();
      }

      final manifest = File('${fresh.path}/manifest.json');
      final comments = File('${fresh.path}/comments.json');
      if (!await manifest.exists() ||
          !await comments.exists() ||
          !await _mapIn(fresh).exists()) {
        throw const WrongCopyException(
            'That file is not a saved bookclub book.');
      }
      final info = jsonDecode(await manifest.readAsString()) as Map;
      if (info['book_id'] != bookId) {
        throw WrongCopyException(
            'That is a copy of "${info['title']}", not of this book.');
      }

      final club = TextMap.fromJson(
          jsonDecode(await _mapIn(fresh).readAsString())
              as Map<String, dynamic>);
      final Uint8List epub;
      if (epubPath != null) {
        epub = await File(epubPath).readAsBytes();
      } else {
        try {
          epub = (await EpubLoader.load(Book(
                  path: '', title: '', author: '', id: bookId)))
              .bytes;
        } catch (e) {
          debugPrint('NO COPY HERE: $e');
          throw const NeedsOwnCopy();
        }
      }
      await EpubCheck.compare(epub, club);
      await File('${fresh.path}/book.epub').writeAsBytes(epub);

      // the likes shown as "mine" were the sender's
      final threads = jsonDecode(await comments.readAsString()) as List;
      for (final t in threads) {
        for (final c in (t['comments'] as List)) {
          c['liked_by_me'] = false;
        }
      }
      await comments.writeAsString(jsonEncode(threads));

      await _swapIn(fresh, bookId);
    } catch (e) {
      if (await fresh.exists()) await fresh.delete(recursive: true);
      rethrow;
    }
  }

  // ---- reading a saved copy ----

  static Future<SavedCopyData?> load(String bookId) async {
    final root = await _root(bookId);
    final file = File('${root.path}/comments.json');
    if (!await file.exists()) return null;

    String? abs(String? rel) {
      if (rel == null || rel.isEmpty) return null;
      // the rest is a link that wasn't saved, or a built-in avatar like 'pfp3'
      return rel.startsWith('media/') ? '${root.path}/$rel' : rel;
    }

    final list = jsonDecode(await file.readAsString()) as List;
    final threads = <CommentThread>[];
    final byThread = <String, List<ReaderComment>>{};

    for (final t in list) {
      final tid = t['id'] as String;
      final comments = <ReaderComment>[];
      for (final c in (t['comments'] as List)) {
        comments.add(ReaderComment(
          id: c['id'] as String,
          parentId: c['parent_id'] as String?,
          userId: (c['author_id'] as String?) ?? '',
          body: (c['body'] as String?) ?? '',
          mediaUrl: abs(c['media_url'] as String?),
          mediaType: c['media_type'] as String?,
          createdAt: DateTime.parse(c['created_at'] as String).toLocal(),
          name: (c['author'] as String?) ?? 'Former member',
          avatar: abs(c['avatar_url'] as String?),
          likes: (c['likes'] as num?)?.toInt() ?? 0,
          likedByMe: c['liked_by_me'] == true,
        ));
      }
      byThread[tid] = comments;
      threads.add(CommentThread(
        id: tid,
        start: t['start'] as int,
        end: t['end'] as int,
        quote: (t['quote'] as String?) ?? '',
        createdBy: '',
        count: comments.length,
        afterChapter: CommentThread.endsChapter(t['start'] as int,
            t['end'] as int, (t['quote'] as String?) ?? ''),
      ));
    }
    return SavedCopyData(threads, byThread);
  }

  /// Every saved book on this phone, also from bookclubs that are gone.
  static Future<List<SavedBookInfo>> listSaved() async {
    final base = await _base();
    if (!await base.exists()) return [];
    final out = <SavedBookInfo>[];
    await for (final e in base.list()) {
      if (e is! Directory || e.path.endsWith('.saving')) continue;
      final manifest = File('${e.path}/manifest.json');
      if (!await manifest.exists()) continue;
      try {
        final m = jsonDecode(await manifest.readAsString()) as Map;
        final cover = File('${e.path}/cover.jpg');
        out.add(SavedBookInfo(
          id: m['book_id'] as String,
          title: (m['title'] as String?) ?? '',
          author: (m['author'] as String?) ?? '',
          coverPath: await cover.exists() ? cover.path : null,
          savedAt: DateTime.parse(m['saved_at'] as String),
          bytes: (m['bytes'] as num?)?.toInt() ?? 0,
        ));
      } catch (_) {}
    }
    out.sort((a, b) => b.savedAt.compareTo(a.savedAt));
    return out;
  }

  static Future<void> delete(String bookId) async {
    final root = await _root(bookId);
    final map = _mapIn(root);
    if (await map.exists()) {
      final club = TextMap.fromJson(
          jsonDecode(await map.readAsString()) as Map<String, dynamic>);
      await Places.release(bookId, File('${root.path}/book.epub'), club);
    }
    if (await root.exists()) await root.delete(recursive: true);
  }
}