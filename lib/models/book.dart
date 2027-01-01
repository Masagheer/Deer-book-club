class Book {
  final String path;
  final String title;
  final String author;
  final String? coverPath;

  // Bookclub / Supabase fields
  final String? id;
  final String? bookclubId;
  final String? coverUrl;
  final String? epubPath;
  final int? chapterCount;
  final int? pageCount;
  final String? startedAt;
  final String? audiobookUrl; // a website to listen to it

  Book({
    required this.path,
    required this.title,
    required this.author,
    this.coverPath,
    this.id,
    this.bookclubId,
    this.coverUrl,
    this.epubPath,
    this.chapterCount,
    this.pageCount,
    this.startedAt,
    this.audiobookUrl,
  });

  Book copyWith({
    String? path,
    String? title,
    String? author,
    String? coverPath,
    String? id,
    String? bookclubId,
    String? coverUrl,
    String? epubPath,
    int? chapterCount,
    int? pageCount,
    String? startedAt,
    String? audiobookUrl,
  }) {
    return Book(
      path: path ?? this.path,
      title: title ?? this.title,
      author: author ?? this.author,
      coverPath: coverPath ?? this.coverPath,
      id: id ?? this.id,
      bookclubId: bookclubId ?? this.bookclubId,
      coverUrl: coverUrl ?? this.coverUrl,
      epubPath: epubPath ?? this.epubPath,
      chapterCount: chapterCount ?? this.chapterCount,
      pageCount: pageCount ?? this.pageCount,
      startedAt: startedAt ?? this.startedAt,
      audiobookUrl: audiobookUrl ?? this.audiobookUrl,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'path': path,
      'title': title,
      'author': author,
      'coverPath': coverPath,
      'id': id,
      'bookclubId': bookclubId,
      'coverUrl': coverUrl,
      'epubPath': epubPath,
      'chapterCount': chapterCount,
      'pageCount': pageCount,
      'startedAt': startedAt,
      'audiobookUrl': audiobookUrl,
    };
  }

  factory Book.fromJson(Map<String, dynamic> json) {
    return Book(
      path: json['path'] as String? ?? '',
      title: json['title'] as String? ?? 'Unknown Title',
      author: json['author'] as String? ?? 'Unknown Author',
      coverPath: json['coverPath'] as String?,
      id: json['id'] as String?,
      bookclubId: json['bookclubId'] as String?,
      coverUrl: json['coverUrl'] as String?,
      epubPath: json['epubPath'] as String?,
      chapterCount: json['chapterCount'] as int?,
      pageCount: json['pageCount'] as int?,
      startedAt: json['startedAt'] as String?,
      audiobookUrl: json['audiobookUrl'] as String?,
    );
  }
}