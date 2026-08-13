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

  Book({
    required this.path,
    required this.title,
    required this.author,
  });

  Map<String, dynamic> toJson() {
    return {
      'path': path,
      'title': title,
      'author': author,
    };
  }

  factory Book.fromJson(Map<String, dynamic> json) {
    return Book(
      path: json['path'],
      title: json['title'],
      author: json['author'],
    );
  }
}