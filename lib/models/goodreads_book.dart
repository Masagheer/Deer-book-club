// Plain Dart on purpose (no Flutter imports): this file is also used inside
// the parsing isolate.

enum ImportStatus { read, reading, dnf }

extension ImportStatusX on ImportStatus {
  String get dbValue => name; // 'read' | 'reading' | 'dnf'
  String get label => switch (this) {
        ImportStatus.read => 'Read',
        ImportStatus.reading => 'Reading',
        ImportStatus.dnf => 'Did Not Finish',
      };
  static ImportStatus? fromName(String? s) {
    for (final v in ImportStatus.values) {
      if (v.name == s) return v;
    }
    return null;
  }
}

enum ImportErrorKind {
  invalid, // not readable as CSV
  empty, // no rows
  unsupportedFormat, // e.g. .xlsx
  unsupportedStructure, // CSV, but not a Goodreads export
  noEligible, // only Want to Read etc.
  parsing, // unexpected failure
  saveFailed, // writing to Supabase failed
  offline,
}

class GoodreadsImportError implements Exception {
  final ImportErrorKind kind;
  final String message;
  const GoodreadsImportError(this.kind, this.message);
  @override
  String toString() => 'GoodreadsImportError($kind): $message';
}

String normKey(String s) => s
    .toLowerCase()
    .replaceAll(RegExp(r'[^a-z0-9]+'), ' ')
    .trim();

class GoodreadsBook {
  final String sourceId; // Goodreads "Book Id"
  final String title;
  final String author;
  final List<String> additionalAuthors;
  final String? series;
  final String? seriesNumber;
  final String? isbn10;
  final String? isbn13;
  final int? pages;
  final double? rating; // null = unrated (Goodreads uses 0)
  final String? dateRead; // 'YYYY-MM-DD' or null. Never invented.
  final String? dateAdded;
  final int readCount;

  /// null = ambiguous, the user must choose before it can be imported.
  ImportStatus? status;
  final String? reviewReason;

  String? coverUrl;
  bool coverChecked;
  bool selected;
  bool removed;
  bool duplicate;
  bool imported; // already written to Supabase in this session

  GoodreadsBook({
    required this.sourceId,
    required this.title,
    required this.author,
    this.additionalAuthors = const [],
    this.series,
    this.seriesNumber,
    this.isbn10,
    this.isbn13,
    this.pages,
    this.rating,
    this.dateRead,
    this.dateAdded,
    this.readCount = 0,
    this.status,
    this.reviewReason,
    this.coverUrl,
    this.coverChecked = false,
    this.selected = false,
    this.removed = false,
    this.duplicate = false,
    this.imported = false,
  });

  bool get needsReview => status == null;
  String get matchKey => '${normKey(title)}|${normKey(author)}';

  Map<String, dynamic> toJson() => {
        'sourceId': sourceId,
        'title': title,
        'author': author,
        'additionalAuthors': additionalAuthors,
        'series': series,
        'seriesNumber': seriesNumber,
        'isbn10': isbn10,
        'isbn13': isbn13,
        'pages': pages,
        'rating': rating,
        'dateRead': dateRead,
        'dateAdded': dateAdded,
        'readCount': readCount,
        'status': status?.name,
        'reviewReason': reviewReason,
        'coverUrl': coverUrl,
        'coverChecked': coverChecked,
        'selected': selected,
        'removed': removed,
        'duplicate': duplicate,
        'imported': imported,
      };

  factory GoodreadsBook.fromJson(Map<String, dynamic> j) => GoodreadsBook(
        sourceId: j['sourceId'] as String,
        title: j['title'] as String,
        author: j['author'] as String,
        additionalAuthors:
            ((j['additionalAuthors'] as List?) ?? const []).cast<String>(),
        series: j['series'] as String?,
        seriesNumber: j['seriesNumber'] as String?,
        isbn10: j['isbn10'] as String?,
        isbn13: j['isbn13'] as String?,
        pages: (j['pages'] as num?)?.toInt(),
        rating: (j['rating'] as num?)?.toDouble(),
        dateRead: j['dateRead'] as String?,
        dateAdded: j['dateAdded'] as String?,
        readCount: (j['readCount'] as num?)?.toInt() ?? 0,
        status: ImportStatusX.fromName(j['status'] as String?),
        reviewReason: j['reviewReason'] as String?,
        coverUrl: j['coverUrl'] as String?,
        coverChecked: j['coverChecked'] as bool? ?? false,
        selected: j['selected'] as bool? ?? false,
        removed: j['removed'] as bool? ?? false,
        duplicate: j['duplicate'] as bool? ?? false,
        imported: j['imported'] as bool? ?? false,
      );

  /// Row for public.user_books (see goodreads_user_books.sql).
  Map<String, dynamic> toRow(String userId) => {
        'user_id': userId,
        'source': 'goodreads',
        'source_book_id': sourceId,
        'title': title,
        'author': author,
        'additional_authors': additionalAuthors,
        'series': series,
        'series_number': seriesNumber,
        'isbn10': isbn10,
        'isbn13': isbn13,
        'pages': pages,
        'cover_url': coverUrl,
        'status': status!.dbValue,
        'rating': rating,
        'date_read': dateRead,
        'read_count': readCount,
      };
}

/// Pulls a profile id out of any Goodreads profile link.
class GoodreadsUrl {
  // Not anchored: the Goodreads app's share text looks like
  // "Check out my profile on Goodreads! https://www.goodreads.com/user/show/123-name"
  static final _re = RegExp(
      r'(?:https?://)?(?:www\.)?goodreads\.com/user/show/(\d+)',
      caseSensitive: false);

  /// Returns the clean profile URL found ANYWHERE in [input], or null.
  static String? extract(String input) {
    final m = _re.firstMatch(input.trim());
    if (m == null) return null;
    return 'https://www.goodreads.com/user/show/${m.group(1)}';
  }

  /// Same as [extract] (kept so older callers keep working).
  static String? canonical(String input) => extract(input);
}
