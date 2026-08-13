class Book {
  final String path;
  final String title;
  final String author;
  final String? coverPath;

  Book({
    required this.path,
    required this.title,
    required this.author,
    this.coverPath,
  });

  Book copyWith({String? coverPath}) {
    return Book(
      path: path,
      title: title,
      author: author,
      coverPath: coverPath ?? this.coverPath,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'path': path,
      'title': title,
      'author': author,
      'coverPath': coverPath,
    };
  }

  factory Book.fromJson(Map<String, dynamic> json) {
    return Book(
      path: json['path'],
      title: json['title'],
      author: json['author'],
      coverPath: json['coverPath'],
    );
  }
}