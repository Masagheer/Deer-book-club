class BookclubBook {
  final String id;
  final String bookclubId;
  final String title;
  final String author;
  final String? coverUrl;
  final String epubPath;
  final DateTime createdAt;

  BookclubBook({
    required this.id,
    required this.bookclubId,
    required this.title,
    required this.author,
    this.coverUrl,
    required this.epubPath,
    required this.createdAt,
  });

  factory BookclubBook.fromMap(Map<String, dynamic> map) {
    return BookclubBook(
      id: map['id'],
      bookclubId: map['bookclub_id'],
      title: map['title'],
      author: map['author'],
      coverUrl: map['cover_url'],
      epubPath: map['epub_path'],
      createdAt: DateTime.parse(map['created_at']),
    );
  }
}