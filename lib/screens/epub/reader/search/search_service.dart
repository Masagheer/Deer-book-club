import 'dart:math' as math;

import '../models/reader_models.dart';

class SearchResult {
  final int start; // character range in the whole book: [start, end)
  final int end;
  final String before;
  final String match;
  final String after;

  const SearchResult({
    required this.start,
    required this.end,
    required this.before,
    required this.match,
    required this.after,
  });
}

class SearchService {
  static const int maxResults = 1000;

  /// Finds [query] anywhere in the book, in reading order.
  static List<SearchResult> search(
    List<ReaderChapter> chapters,
    String query,
  ) {
    final q = query.trim();
    if (q.length < 2) return [];

    final re = RegExp(RegExp.escape(q), caseSensitive: false);
    final out = <SearchResult>[];
    int global = 0; // same counting as the parser and paginator

    for (final chapter in chapters) {
      for (final block in chapter.blocks) {
        final text = block.text;

        for (final m in re.allMatches(text)) {
          // a bit of text before and after, cut on word edges
          var from = math.max(0, m.start - 40);
          if (from > 0) {
            final sp = text.indexOf(' ', from);
            if (sp != -1 && sp < m.start) from = sp + 1;
          }
          var to = math.min(text.length, m.end + 70);
          if (to < text.length) {
            final sp = text.lastIndexOf(' ', to);
            if (sp > m.end) to = sp;
          }

          out.add(SearchResult(
            start: global + m.start,
            end: global + m.end,
            before: (from > 0 ? '…' : '') + text.substring(from, m.start),
            match: text.substring(m.start, m.end),
            after: text.substring(m.end, to) + (to < text.length ? '…' : ''),
          ));

          if (out.length >= maxResults) return out;
        }

        global += text.length + 1;
      }
    }
    return out;
  }
}