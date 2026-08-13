import 'package:image/image.dart';

class Book {
  final String path;
  final String title;
  final String author;
  final Image? cover;

  Book({
    required this.path,
    required this.title,
    required this.author,
    this.cover,
  });
}