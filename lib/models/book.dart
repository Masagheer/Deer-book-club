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
    String? coverPath,
    String? id,
    String? bookclubId,
    String? coverUrl,
    String? epubPath,
  }) {
    return Book(
      path: path,
      title: title,
      author: author,
      coverPath: coverPath ?? this.coverPath,
      id: id ?? this.id,
      bookclubId: bookclubId ?? this.bookclubId,
      coverUrl: coverUrl ?? this.coverUrl,
      epubPath: epubPath ?? this.epubPath,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'path': path,
      'title': title,
      'author': author,
      'coverPath': coverPath,

      // Only present when applicable to a bookclub book
      'id': id,
      'bookclubId': bookclubId,
      'coverUrl': coverUrl,
      'epubPath': epubPath,
    };
  }

  factory Book.fromJson(Map<String, dynamic> json) {
    return Book(
      path: json['path'],
      title: json['title'],
      author: json['author'],
      coverPath: json['coverPath'],
      id: json['id'],
      bookclubId: json['bookclubId'],
      coverUrl: json['coverUrl'],
      epubPath: json['epubPath'],
    );
  }
}