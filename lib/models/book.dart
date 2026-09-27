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
  final String? startedAt;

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
    this.startedAt,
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
    String? startedAt,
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
      startedAt: startedAt ?? this.startedAt,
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
      'startedAt': startedAt,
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
      startedAt: json['startedAt'] as String?,
    );
  }
}