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
}