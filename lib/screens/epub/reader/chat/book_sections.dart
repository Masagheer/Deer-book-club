import '../models/reader_models.dart';

/// A chapter as the reader thinks of it. A book file can be cut up in other
/// ways, so these follow the table of contents.
class BookSection {
  final int start; // characters in this copy: [start, end)
  final int end;
  final String title; // as in the table of contents
  final bool last; // nothing to read after it

  const BookSection({
    required this.start,
    required this.end,
    required this.title,
    required this.last,
  });

  static final _numbered = RegExp(
    r'^(?:chapter\s+([\divxlc]+|[a-z]+(?:-[a-z]+)?)\b|(\d{1,3})(?:\s*[.:–—-]|\s*$)|([IVXLC]+)(?:\s*[.:–—]|\s*$))',
    caseSensitive: false,
  );

  /// "chapter 13", or the title itself when it has no number.
  String get name {
    final m = _numbered.firstMatch(title);
    if (m == null) return title;
    final n = m[1] ?? m[2] ?? m[3]!;
    final roman = RegExp(r'^[ivxlc]+$', caseSensitive: false).hasMatch(n);
    return 'chapter ${roman ? n.toUpperCase() : n.toLowerCase()}';
  }

  /// The name at the start of a sentence or title.
  String get heading => '${name[0].toUpperCase()}${name.substring(1)}';

  // nobody needs to talk about these
  static final _extra = RegExp(
    r'^(cover|title page|copyright|contents|table of contents|dedication|'
    r'acknowledge?ments?|about the (author|publisher)|also by|praise for|'
    r'notes|bibliography|index|newsletter)\b',
    caseSensitive: false,
  );
  static const _short = 1500; // a title page or a dedication, in characters

  /// The chapters that are worth a chat.
  static List<BookSection> of(List<ReaderChapter> chapters, List<TocNode> toc) {
    var total = 0;
    final files = <int>{}; // where a new page starts
    for (final c in chapters) {
      files.add(total);
      for (final b in c.blocks) {
        total += b.text.length + 1;
      }
    }
    final titles = <int, String>{}; // of parts in one spot, the innermost
    void walk(List<TocNode> nodes) {
      for (final n in nodes) {
        titles[n.charOffset!] = n.title.trim();
        walk(n.children);
      }
    }

    walk(toc);
    var starts = titles.keys.where(files.contains).toList()..sort();
    // the whole book in one file
    if (starts.length < 3) starts = titles.keys.toList()..sort();

    final all = [
      for (final (i, s) in starts.indexed)
        BookSection(
          start: s,
          end: i + 1 < starts.length ? starts[i + 1] : total,
          title: titles[s]!,
          last: i + 1 == starts.length,
        ),
    ];
    return [
      for (final s in all)
        if (s.end - s.start >= _short &&
            s.title.isNotEmpty &&
            !_extra.hasMatch(s.title))
          s,
    ];
  }
}
