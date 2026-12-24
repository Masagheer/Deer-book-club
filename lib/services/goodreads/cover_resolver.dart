import 'package:http/http.dart' as http;
import 'package:deer_bookclub_app/models/goodreads_book.dart';
// Your existing service (the path may differ in your project)
import 'package:deer_bookclub_app/screens/bookclub/completion/open_library_service.dart';

/// Goodreads exports contain NO covers, so we look them up.
/// 1) by ISBN (cheap, exact)  2) by title + author search (fallback).
/// A cover is only used if Open Library confirms it exists.
class CoverResolver {
  CoverResolver._();

  static const _ua = {'User-Agent': 'DeerBookclub/1.0'};

  static String _titleKey(String t) => normKey(t.split(':').first);

  static Future<String?> resolve(GoodreadsBook b) async {
    for (final isbn in [b.isbn13, b.isbn10]) {
      if (isbn == null) continue;
      final url = 'https://covers.openlibrary.org/b/isbn/$isbn-M.jpg';
      try {
        final r = await http
            .head(Uri.parse('$url?default=false'), headers: _ua)
            .timeout(const Duration(seconds: 8));
        if (r.statusCode == 200) return url;
      } catch (_) {}
    }

    try {
      final results = await OpenLibraryService.search('${b.title} ${b.author}');
      final want = _titleKey(b.title);
      for (final r in results) {
        if (r.coverUrl != null && _titleKey(r.title) == want) return r.coverUrl;
      }
    } catch (_) {}
    return null; // honest: no confirmed cover
  }

  /// Worker pool: a few requests at a time (be kind to Open Library).
  static Future<void> resolveAll(
    List<GoodreadsBook> books, {
    int concurrency = 4,
    required bool Function() cancelled,
    required void Function(GoodreadsBook book) onEach,
  }) async {
    var next = 0;
    Future<void> worker() async {
      while (true) {
        if (cancelled()) return;
        final i = next++;
        if (i >= books.length) return;
        final b = books[i];
        if (!b.coverChecked) {
          b.coverUrl = await resolve(b);
          b.coverChecked = true;
        }
        onEach(b);
      }
    }

    await Future.wait(List.generate(concurrency, (_) => worker()));
  }
}
