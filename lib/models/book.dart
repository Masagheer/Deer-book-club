import 'package:image/image.dart';

// class Book {
//   final String path;
//   final String title;
//   final String author;
//   final Image? cover;

//   Book({
//     required this.path,
//     required this.title,
//     required this.author,
//     this.cover,
//   });
// }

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