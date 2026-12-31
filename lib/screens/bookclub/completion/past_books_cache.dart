import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'package:path_provider/path_provider.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'package:deer_bookclub_app/models/book.dart';
import 'package:deer_bookclub_app/models/book_progress.dart';
import 'package:deer_bookclub_app/services/phone_paths.dart';

import 'book_completion_service.dart';

/// Keeps the Past Books shelf (and its covers) on the phone so it
/// shows instantly and works offline. The server stays the source of truth.
class PastBooksCache {
  static Future<Directory> _dir(String clubId) async {
    final base = await getApplicationSupportDirectory();
    final me = Supabase.instance.client.auth.currentUser?.id ?? 'anon';
    final d = Directory('${base.path}/past_books/$me/$clubId');
    await d.create(recursive: true);
    return d;
  }

  static Map<String, dynamic> _toMap(PastBook p) => {
        'id': p.book.id,
        'club': p.book.bookclubId,
        'title': p.book.title,
        'author': p.book.author,
        'coverUrl': p.book.coverUrl,
        'coverPath': p.book.coverPath,
        'chapterCount': p.book.chapterCount,
        'startedAt': p.book.startedAt,
        'source': p.source,
        'completedAt': p.completedAt?.toIso8601String(),
        'startedOn': p.startedOn?.toIso8601String(),
        'cleanupAfter': p.cleanupAfter?.toIso8601String(),
        'cleaned': p.cleaned,
        'avgRating': p.avgRating,
        'ratingCount': p.ratingCount,
        'dropped': p.dropped,
        'mine': p.mine?.name,
      };

  static DateTime? _d(dynamic v) =>
      v == null ? null : DateTime.tryParse(v as String)?.toLocal();

  static PastBook _fromMap(Map m) => PastBook(
        book: Book(
          path: '',
          title: m['title'] as String,
          author: m['author'] as String,
          coverPath: m['coverPath'] as String?,
          id: m['id'] as String,
          bookclubId: m['club'] as String,
          coverUrl: m['coverUrl'] as String?,
          epubPath: '',
          chapterCount: m['chapterCount'] as int?,
          startedAt: m['startedAt'] as String?,
        ),
        source: (m['source'] as String?) ?? 'app',
        completedAt: _d(m['completedAt']),
        startedOn: _d(m['startedOn']),
        cleanupAfter: _d(m['cleanupAfter']),
        cleaned: m['cleaned'] == true,
        avgRating: (m['avgRating'] as num?)?.toDouble(),
        ratingCount: (m['ratingCount'] as num?)?.toInt() ?? 0,
        dropped: m['dropped'] == true,
        mine: ReadingStatus.values.asNameMap()[m['mine']],
      );

  static Future<List<Map>> _read(String clubId) async {
    try {
      final f = File('${(await _dir(clubId)).path}/shelf.json');
      if (!await f.exists()) return [];
      final rows = (jsonDecode(await f.readAsString()) as List).cast<Map>();
      // an update can move the app's folder on iPhones (see phone_paths.dart)
      final base = (await getApplicationSupportDirectory()).path;
      for (final m in rows) {
        final cover = m['coverPath'] as String?;
        if (cover != null) {
          m['coverPath'] = movedPath(cover, base: base, folder: 'past_books');
        }
      }
      return rows;
    } catch (e) {
      debugPrint('PAST BOOKS CACHE READ ERROR: $e');
      return [];
    }
  }

  /// What was saved last time (covers already point at local files).
  static Future<List<PastBook>> load(String clubId) async {
    final rows = await _read(clubId);
    return rows.map(_fromMap).map((p) {
      final path = p.book.coverPath;
      // a cover file that has gone missing falls back to the web link
      if (path != null && !File(path).existsSync()) {
        return _withCover(p, null);
      }
      return p;
    }).toList();
  }

  static PastBook _withCover(PastBook p, String? path) => PastBook(
        book: Book(
          path: p.book.path,
          title: p.book.title,
          author: p.book.author,
          coverPath: path,
          id: p.book.id,
          bookclubId: p.book.bookclubId,
          coverUrl: p.book.coverUrl,
          epubPath: p.book.epubPath,
          chapterCount: p.book.chapterCount,
          startedAt: p.book.startedAt,
        ),
        source: p.source,
        completedAt: p.completedAt,
        startedOn: p.startedOn,
        cleanupAfter: p.cleanupAfter,
        cleaned: p.cleaned,
        avgRating: p.avgRating,
        ratingCount: p.ratingCount,
        dropped: p.dropped,
        mine: p.mine,
      );

  /// Saves the fresh shelf, downloads covers that aren't on the phone yet,
  /// deletes covers of books that are gone, and returns the shelf with
  /// local cover paths filled in.
  static Future<List<PastBook>> sync(String clubId, List<PastBook> fresh) async {
    try {
      final dir = await _dir(clubId);
      final covers = Directory('${dir.path}/covers');
      await covers.create(recursive: true);

      final old = {for (final m in await _read(clubId)) m['id'] as String: m};
      final keep = <String>{};
      final out = <PastBook>[];

      for (final p in fresh) {
        final url = p.book.coverUrl;
        String? path;

        if (url != null && url.startsWith('http')) {
          final o = old[p.book.id];
          final oldPath = o?['coverPath'] as String?;
          if (o != null &&
              o['coverUrl'] == url &&
              oldPath != null &&
              File(oldPath).existsSync()) {
            path = oldPath; // already on the phone
          } else {
            try {
              final r = await http
                  .get(Uri.parse(url))
                  .timeout(const Duration(seconds: 15));
              if (r.statusCode == 200 && r.bodyBytes.isNotEmpty) {
                final f = File(
                    '${covers.path}/${p.book.id}_${DateTime.now().millisecondsSinceEpoch}.jpg');
                await f.writeAsBytes(r.bodyBytes);
                path = f.path;
              }
            } catch (e) {
              debugPrint('PAST BOOK COVER ERROR: $e'); // keeps the web link
            }
          }
        }
        if (path != null) keep.add(path);
        out.add(_withCover(p, path));
      }

      // remove covers that nothing uses any more
      await for (final f in covers.list()) {
        if (f is File && !keep.contains(f.path)) {
          try {
            await f.delete();
          } catch (_) {}
        }
      }

      await File('${dir.path}/shelf.json')
          .writeAsString(jsonEncode(out.map(_toMap).toList()));
      return out;
    } catch (e) {
      debugPrint('PAST BOOKS CACHE SYNC ERROR: $e');
      return fresh; // the cache failing never breaks the shelf
    }
  }

  /// Drops one book right away (after removing it).
  static Future<void> remove(String clubId, String bookId) async {
    try {
      final rows = await _read(clubId);
      final rest = rows.where((m) => m['id'] != bookId).toList();
      for (final m in rows.where((m) => m['id'] == bookId)) {
        final path = m['coverPath'] as String?;
        if (path != null) {
          try {
            await File(path).delete();
          } catch (_) {}
        }
      }
      await File('${(await _dir(clubId)).path}/shelf.json')
          .writeAsString(jsonEncode(rest));
    } catch (e) {
      debugPrint('PAST BOOKS CACHE REMOVE ERROR: $e');
    }
  }

  /// Everything for this club (leaving or deleting it).
  static Future<void> clear(String clubId) async {
    try {
      final d = await _dir(clubId);
      if (await d.exists()) await d.delete(recursive: true);
    } catch (e) {
      debugPrint('PAST BOOKS CACHE CLEAR ERROR: $e');
    }
  }
}