import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'package:path_provider/path_provider.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'package:deer_bookclub_app/models/book.dart';

import '../comments/comment_models.dart';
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
  const PreparedSave(this.book, this.export, this.urls, this.bytes);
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

    return PreparedSave(book, export, urls, known ? total : null);
  }

  // ---- step 2: save it ----

  static String _ext(String url) {
    final path = Uri.tryParse(url)?.path.toLowerCase() ?? '';
    for (final e in ['gif', 'png', 'webp', 'jpeg', 'jpg']) {
      if (path.endsWith('.$e')) return e;
    }
    return 'jpg';
  }

  static Future<void> save(
    PreparedSave p,
    void Function(double progress, String label) onProgress,
  ) async {
    final id = p.book.id!;
    final root = await _root(id);
    if (await root.exists()) await root.delete(recursive: true);
    await root.create(recursive: true);

    try {
      onProgress(0.02, 'Saving the book…');
      final epub = await EpubLoader.load(p.book);
      await File('${root.path}/book.epub').writeAsBytes(epub);

      // pictures, GIFs and profile pictures
      await Directory('${root.path}/media').create();
      final saved = <String, String>{};
      final urls = p.urls.toList();
      for (int i = 0; i < urls.length; i++) {
        onProgress(0.1 + 0.8 * (i / (urls.isEmpty ? 1 : urls.length)),
            'Saving pictures ${i + 1} of ${urls.length}…');
        try {
          final r = await http
              .get(Uri.parse(urls[i]))
              .timeout(const Duration(seconds: 30));
          if (r.statusCode == 200 && r.bodyBytes.isNotEmpty) {
            final rel = 'media/$i.${_ext(urls[i])}';
            await File('${root.path}/$rel').writeAsBytes(r.bodyBytes);
            saved[urls[i]] = rel;
          }
        } catch (e) {
          debugPrint('SAVE PICTURE ERROR: $e'); // keeps the online link instead
        }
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
      onProgress(1, 'Saved');
    } catch (e) {
      if (await root.exists()) await root.delete(recursive: true);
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
      return rel.startsWith('http') ? rel : '${root.path}/$rel';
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
      ));
    }
    return SavedCopyData(threads, byThread);
  }

  /// Every saved book, for the "Previous books" shelf.
  static Future<List<SavedBookInfo>> listSaved() async {
    final base = await _base();
    if (!await base.exists()) return [];
    final out = <SavedBookInfo>[];
    await for (final e in base.list()) {
      if (e is! Directory) continue;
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
    if (await root.exists()) await root.delete(recursive: true);
  }
}