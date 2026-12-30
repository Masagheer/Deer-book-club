import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:path_provider/path_provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'package:deer_bookclub_app/models/book.dart';

import '../copies/own_copies.dart';
import '../copies/text_map.dart';

class LoadedEpub {
  final Uint8List bytes;

  /// The club's text, when this is someone's own copy of the book. Null when
  /// the file is the club's, or a personal book.
  final TextMap? club;
  const LoadedEpub(this.bytes, [this.club]);
}

class EpubLoader {
  static const String _bucket = 'bookclub-epubs';

  /// The club's file on this phone.
  static Future<File> clubFile(String bookId) async {
    final dir = await getApplicationDocumentsDirectory();
    return File('${dir.path}/deerbooks/$bookId.epub');
  }

  // Several accounts can use one phone, so having the file isn't enough.
  static String? _allowedKey(String bookId) {
    final me = Supabase.instance.client.auth.currentUser?.id;
    return me == null ? null : 'epub_allowed_${me}_$bookId';
  }

  static Future<void> setAllowed(String bookId, bool allowed) async {
    final key = _allowedKey(bookId);
    if (key == null) return;
    final prefs = await SharedPreferences.getInstance();
    allowed ? await prefs.setBool(key, true) : await prefs.remove(key);
  }

  /// In this order: a saved copy, my own copy, the club's file on this phone,
  /// the club's file on the server. Throws NeedsOwnCopy when none is mine to
  /// read yet.
  static Future<LoadedEpub> load(Book book) async {
    // personal library book: it has a file path and no database id
    if (book.id == null && book.path.isNotEmpty) {
      return LoadedEpub(await File(book.path).readAsBytes());
    }
    final id = book.id!;
    final dir = await getApplicationDocumentsDirectory();
    final saved = File('${dir.path}/deerbooks/$id/book.epub');
    if (await saved.exists() && await saved.length() > 0) {
      final map = File('${dir.path}/deerbooks/$id/textmap.json');
      return LoadedEpub(
        await saved.readAsBytes(),
        // copies saved before own copies existed don't have one
        await map.exists()
            ? TextMap.fromJson(jsonDecode(await map.readAsString())
                as Map<String, dynamic>)
            : null,
      );
    }

    final own = await OwnCopies.find(id);
    if (own != null) return LoadedEpub(await own.file.readAsBytes(), own.club);

    final file = await clubFile(id);
    final here = await file.exists() && await file.length() > 0;
    if (here) {
      final prefs = await SharedPreferences.getInstance();
      final key = _allowedKey(id);
      if (key != null && (prefs.getBool(key) ?? false)) {
        // opens at once, also offline; a "no" counts from the next time
        unawaited(_ask(id).then((_) {}, onError: (_) {}));
        return LoadedEpub(await file.readAsBytes());
      }
    }

    final access = await _ask(id).timeout(const Duration(seconds: 15));
    if (access.file == 'own') throw const NeedsOwnCopy();
    if (access.file != 'club') {
      throw Exception('The file of book $id is no longer available.');
    }
    if (here) return LoadedEpub(await file.readAsBytes());
    return LoadedEpub(await _download(id, file));
  }

  /// Asks the server whether I may read the club's file, and remembers it.
  static Future<BookAccess> _ask(String id) async {
    final access = await BookAccess.of(id);
    if (access.file == 'club') await setAllowed(id, true);
    if (access.file == 'own') {
      await setAllowed(id, false);
      final file = await clubFile(id);
      if (await file.exists()) await file.delete();
    }
    return access;
  }

  static Future<Uint8List> _download(String id, File file) async {
    final row = await Supabase.instance.client
        .from('bookclub_books')
        .select('epub_path')
        .eq('id', id)
        .maybeSingle();
    final path = row?['epub_path'] as String?;
    if (path == null || path.isEmpty) {
      throw Exception('No epub_path found for book $id');
    }

    final bytes =
        await Supabase.instance.client.storage.from(_bucket).download(path);

    // an epub is a zip file, so it must start with "PK"
    if (bytes.length < 4 || bytes[0] != 0x50 || bytes[1] != 0x4B) {
      throw Exception('Downloaded file is not a valid epub.');
    }

    // save it locally for next time
    await file.parent.create(recursive: true);
    await file.writeAsBytes(bytes);
    return bytes;
  }
}
