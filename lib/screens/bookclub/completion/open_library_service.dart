import 'dart:convert';

import 'package:http/http.dart' as http;

class OpenLibraryBook {
  final String key; // e.g. /works/OL45804W
  final String title;
  final String author;
  final String? coverUrl;
  final int? year;
  final int? pages;

  const OpenLibraryBook({
    required this.key,
    required this.title,
    required this.author,
    required this.coverUrl,
    required this.year,
    required this.pages,
  });
}

class OpenLibraryService {
  static Future<List<OpenLibraryBook>> search(String query) async {
    final q = query.trim();
    if (q.length < 2) return [];

    final uri = Uri.https('openlibrary.org', '/search.json', {
      'q': q,
      'limit': '20',
      'fields':
          'key,title,author_name,cover_i,first_publish_year,number_of_pages_median',
    });

    final res = await http
        .get(uri, headers: {'User-Agent': 'DeerBookclub/1.0'})
        .timeout(const Duration(seconds: 12));
    if (res.statusCode != 200) {
      throw Exception('Open Library error ${res.statusCode}');
    }

    final docs = (jsonDecode(res.body)['docs'] as List?) ?? const [];
    final out = <OpenLibraryBook>[];
    for (final d in docs) {
      final m = d as Map;
      final title = (m['title'] as String?)?.trim();
      final key = m['key'] as String?;
      if (title == null || title.isEmpty || key == null) continue;

      final authors = (m['author_name'] as List?)?.cast<String>() ?? const [];
      final cover = m['cover_i'];
      out.add(OpenLibraryBook(
        key: key,
        title: title,
        author: authors.isEmpty ? 'Unknown author' : authors.first,
        coverUrl: cover == null
            ? null
            : 'https://covers.openlibrary.org/b/id/$cover-L.jpg',
        year: (m['first_publish_year'] as num?)?.toInt(),
        pages: (m['number_of_pages_median'] as num?)?.toInt(),
      ));
    }
    return out;
  }

  /// Page count and genres for one book, or null when it isn't there.
  static Future<({int? pages, List<String> genres})?> details(
      String title, String author) async {
    final uri = Uri.https('openlibrary.org', '/search.json', {
      'title': title,
      if (author.isNotEmpty && author != 'Unknown author') 'author': author,
      'limit': '5',
      'fields': 'title,number_of_pages_median,subject',
    });
    final res = await http
        .get(uri, headers: {'User-Agent': 'DeerBookclub/1.0'})
        .timeout(const Duration(seconds: 12));
    if (res.statusCode != 200) {
      throw Exception('Open Library error ${res.statusCode}');
    }

    final wanted = _plain(title);
    for (final d in (jsonDecode(res.body)['docs'] as List?) ?? const []) {
      final m = d as Map;
      if (_plain((m['title'] as String?) ?? '') != wanted) continue;
      return (
        pages: (m['number_of_pages_median'] as num?)?.toInt(),
        genres: genresFrom(((m['subject'] as List?) ?? const []).cast<String>()),
      );
    }
    return null;
  }

  /// 'The Likeness: A Novel' and 'the likeness' are the same book.
  static String _plain(String title) => title
      .split(':')
      .first
      .toLowerCase()
      .replaceAll(RegExp(r'[^\p{L}\p{N}]+', unicode: true), '');

  /// Open Library subjects are free-form ("Fiction, thrillers, suspense"), so
  /// they are counted toward a short list. Returns the best three.
  static List<String> genresFrom(List<String> subjects) {
    const words = {
      'Fantasy': ['fantasy', 'magic', 'dragons', 'witches'],
      'Romance': ['romance', 'love stories'],
      'Horror': ['horror', 'ghost stories', 'haunted'],
      'Thriller': ['thriller', 'suspense'],
      'Mystery': ['mystery', 'detective', 'crime'],
      'Sci-fi': ['science fiction', 'dystopia'],
      'Historical': ['historical fiction', 'fiction, historical'],
      'Young adult': ['young adult'],
      'Classics': ['classic'],
      'Memoir': ['biography', 'autobiography', 'memoir'],
      'Nonfiction': ['nonfiction', 'self-help', 'psychology', 'archaeology'],
      'Poetry': ['poetry'],
      'Comics': ['comics', 'graphic novel', 'manga'],
      'Children': ['juvenile', "children's"],
    };
    final counts = <String, int>{};
    for (final s in subjects.map((s) => s.toLowerCase())) {
      for (final g in words.entries) {
        if (g.value.any(s.contains)) counts[g.key] = (counts[g.key] ?? 0) + 1;
      }
    }
    final best = counts.keys.toList()
      ..sort((a, b) => counts[b]!.compareTo(counts[a]!));
    return best.take(3).toList();
  }
}
