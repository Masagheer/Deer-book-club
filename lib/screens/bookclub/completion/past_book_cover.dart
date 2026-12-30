import 'dart:io';

import 'package:flutter/material.dart';

import 'package:deer_bookclub_app/models/book.dart';
import 'package:deer_bookclub_app/services/image_cache.dart';

/// A finished book's cover: the one kept on the phone when there is one, so it
/// shows at once and offline, otherwise from the web.
class PastBookCover extends StatelessWidget {
  final Book book;
  const PastBookCover(this.book, {super.key});

  Widget _placeholder() =>
      Image.asset('assets/bookplaceholder.png', fit: BoxFit.cover);

  @override
  Widget build(BuildContext context) {
    final local = book.coverPath;
    if (local != null && File(local).existsSync()) {
      return Image.file(
        File(local),
        fit: BoxFit.cover,
        errorBuilder: (_, __, ___) => _placeholder(),
      );
    }
    final url = book.coverUrl;
    if (url != null && url.isNotEmpty) {
      return Image(
        image: netImage(url, width: kCoverWidth),
        fit: BoxFit.cover,
        errorBuilder: (_, __, ___) => _placeholder(),
      );
    }
    return _placeholder();
  }
}
