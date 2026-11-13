import 'dart:convert';

import 'package:http/http.dart' as http;

class GifItem {
  final String id;
  final String url;
  const GifItem(this.id, this.url);
}

class GiphyService {
  // paste your GIPHY API key here
  static const String apiKey = 'ew3vfBZnjHjrItxQ1mweCPYzPqX6kGsl';

  static bool get hasKey => !apiKey.startsWith('PASTE');

  /// Trending GIFs when [query] is empty, otherwise search results.
  static Future<List<GifItem>> load(String query) async {
    final q = query.trim();
    final uri = Uri.https(
      'api.giphy.com',
      q.isEmpty ? '/v1/gifs/trending' : '/v1/gifs/search',
      {
        'api_key': apiKey,
        if (q.isNotEmpty) 'q': q,
        'limit': '30',
        'rating': 'pg-13',
      },
    );

    final res = await http.get(uri).timeout(const Duration(seconds: 12));
    if (res.statusCode != 200) {
      throw Exception('GIPHY error ${res.statusCode}');
    }

    final data = (jsonDecode(res.body)['data'] as List?) ?? const [];
    final out = <GifItem>[];
    for (final d in data) {
      final images = (d as Map)['images'] as Map?;
      final url = (images?['fixed_width'] as Map?)?['url'] as String?;
      if (url != null) out.add(GifItem(d['id'] as String, url));
    }
    return out;
  }
}