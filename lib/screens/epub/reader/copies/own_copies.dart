import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../bookmarks/bookmarks.dart';
import '../highlights/highlights.dart';
import 'epub_check.dart';
import 'text_map.dart';

/// The reader has to add their own EPUB before this book can be opened.
class NeedsOwnCopy implements Exception {
  const NeedsOwnCopy();
}

/// What the server says about a club book and me.
class BookAccess {
  /// club = I may read the club's file, own = I need my own copy,
  /// none = there is no file any more.
  final String file;
  final bool ownCopies; // everyone reads their own copy of this book
  final bool shared; // someone confirmed the club's file may be shared
  final bool canCheck;
  final String? link; // where to get the same book

  const BookAccess(this.file, {
    this.ownCopies = false,
    this.shared = false,
    this.canCheck = false,
    this.link,
  });

  static Future<BookAccess> of(String bookId) async {
    final j = await Supabase.instance.client
        .rpc('my_book_copy', params: {'p_book': bookId});
    if (j is! Map) return const BookAccess('none');
    return BookAccess(
      j['access'] as String,
      ownCopies: j['own_copies'] == true,
      shared: j['shared'] == true,
      canCheck: j['can_check'] == true,
      link: j['copy_url'] as String?,
    );
  }
}

/// The switch for the whole app.
class OwnCopiesSetting {
  final bool on;
  final bool canChange;
  const OwnCopiesSetting(this.on, this.canChange);

  static Future<OwnCopiesSetting> load() async {
    final j = await Supabase.instance.client.rpc('own_copies_setting') as Map;
    return OwnCopiesSetting(j['on'] == true, j['can_change'] == true);
  }

  static Future<void> set(bool on) => Supabase.instance.client
      .rpc('set_own_copies', params: {'p_on': on});
}

class OwnCopy {
  final File file;
  final String name; // of the file they picked
  final int bytes;
  final TextMap club; // the text it was checked against
  const OwnCopy(this.file, this.name, this.bytes, this.club);
}

/// The EPUBs members added themselves. They stay on this phone, apart for each
/// account: `deerbooks/own/(user)/(book).epub`, with a .json beside it.
class OwnCopies {
  static String? get _me => Supabase.instance.client.auth.currentUser?.id;

  static Future<File?> _file(String bookId) async {
    final me = _me;
    if (me == null) return null;
    final dir = await getApplicationDocumentsDirectory();
    return File('${dir.path}/deerbooks/own/$me/$bookId.epub');
  }

  static File _info(File epub) => File(p.setExtension(epub.path, '.json'));

  static Future<OwnCopy?> find(String bookId) async {
    final epub = await _file(bookId);
    if (epub == null) return null;
    final info = _info(epub);
    if (!await info.exists() || !await epub.exists()) return null;
    try {
      final j = jsonDecode(await info.readAsString()) as Map<String, dynamic>;
      return OwnCopy(
        epub,
        j['name'] as String,
        await epub.length(),
        TextMap.fromJson(j['map'] as Map<String, dynamic>),
      );
    } catch (e) {
      debugPrint('OWN COPY ERROR: $e');
      return null;
    }
  }

  static Future<TextMap> _clubText(String bookId) async {
    final row = await Supabase.instance.client
        .from('book_text_maps')
        .select('map')
        .eq('book_id', bookId)
        .maybeSingle();
    if (row == null) {
      throw const EpubProblem(
          'This book can\'t be checked yet. Ask an admin to remove it and add '
          'it again with the newest version of the app.');
    }
    return TextMap.fromJson(row['map'] as Map<String, dynamic>);
  }

  /// Checks the picked file and keeps it, in place of an earlier copy. Throws
  /// an EpubProblem, and changes nothing, when it isn't the club's book.
  static Future<void> add(String bookId, String path) async {
    final bytes = await File(path).readAsBytes();
    final club = await _clubText(bookId);
    await EpubCheck.compare(bytes, club);

    await _release(bookId); // while the old copy is still here
    final epub = (await _file(bookId))!;
    final info = _info(epub);
    await epub.parent.create(recursive: true);
    if (await info.exists()) await info.delete();
    await epub.writeAsBytes(bytes, flush: true);
    // written last: only now does it count
    await info.writeAsString(jsonEncode({
      'name': p.basename(path),
      'map': club.toJson(),
    }));
  }

  /// Progress, highlights, notes and comments stay.
  static Future<void> remove(String bookId) async {
    await _release(bookId);
    final epub = await _file(bookId);
    if (epub == null) return;
    for (final f in [_info(epub), epub]) {
      if (await f.exists()) await f.delete();
    }
  }

  static Future<void> _release(String bookId) async {
    final old = await find(bookId);
    if (old != null) await Places.release(bookId, old.file, old.club);
  }
}

/// My place, bookmarks and highlights are kept on the phone as positions in
/// the copy I read. When I change copies they first go back to positions in
/// the club's text, and the next copy starts from those.
class Places {
  static String posKey(String bookId) => 'epub_pos_$bookId';

  /// How far I am (0 to 1) in a book of my own library.
  static String partKey(String bookId) => 'epub_part_$bookId';

  /// The id of a book of my own library: whose it is and its file name.
  static String localId(String path) {
    final parts = path.split('/');
    return 'local_${parts.sublist(parts.length < 2 ? 0 : parts.length - 2).join('_')}';
  }

  static String _copyKey(String bookId) => 'epub_text_$bookId';

  /// Call when a book is opened, before reading any of them.
  static Future<void> enter(String bookId, CopyMap map) async {
    final prefs = await SharedPreferences.getInstance();
    final now = prefs.getString(_copyKey(bookId));
    if (now == map.hash) return;
    if (now == null && map.isSame) return;
    if (now == null) {
      await _move(bookId, map.toCopy,
          (h) => map.locate(h.start, h.end, h.text));
    }
    map.isSame
        ? await prefs.remove(_copyKey(bookId))
        : await prefs.setString(_copyKey(bookId), map.hash);
  }

  /// Back to the club's text, because [file] is about to be replaced.
  static Future<void> release(String bookId, File file, TextMap club) async {
    final prefs = await SharedPreferences.getInstance();
    final now = prefs.getString(_copyKey(bookId));
    if (now == null) return;
    try {
      final (_, map) = await EpubCheck.open(await file.readAsBytes(), club);
      if (now == map.hash) {
        await _move(bookId, map.toClub,
            (h) => (start: map.toClub(h.start), end: map.toClub(h.end)));
      }
    } catch (e) {
      debugPrint('PLACES ERROR: $e'); // a rough place is better than no change
    }
    await prefs.remove(_copyKey(bookId));
  }

  static Future<void> _move(
    String bookId,
    int Function(int) place,
    ({int start, int end}) Function(ReaderHighlight) highlight,
  ) async {
    final prefs = await SharedPreferences.getInstance();
    final pos = prefs.getInt(posKey(bookId));
    if (pos != null) await prefs.setInt(posKey(bookId), place(pos));

    final marks = await BookmarkStore.load(bookId);
    if (marks.isNotEmpty) {
      await BookmarkStore.save(bookId, [
        for (final b in marks)
          ReaderBookmark(
            id: b.id,
            charOffset: place(b.charOffset),
            section: b.section,
            excerpt: b.excerpt,
            createdAt: b.createdAt,
          ),
      ]);
    }
    final lines = await HighlightStore.load(bookId);
    if (lines.isNotEmpty) {
      await HighlightStore.save(bookId, [
        for (final h in lines)
          if (highlight(h) case final at)
            h.copyWith(start: at.start, end: at.end),
      ]);
    }
  }
}
