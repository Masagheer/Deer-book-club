import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

class ReaderBookmark {
  final String id;
  final int charOffset; // start of the bookmarked page, in characters
  final String section; // chapter / part name when it was saved
  final String excerpt; // first words of the page
  final DateTime createdAt;

  const ReaderBookmark({
    required this.id,
    required this.charOffset,
    required this.section,
    required this.excerpt,
    required this.createdAt,
  });

  Map<String, dynamic> toJson() => {
        'id': id,
        'charOffset': charOffset,
        'section': section,
        'excerpt': excerpt,
        'createdAt': createdAt.toIso8601String(),
      };

  factory ReaderBookmark.fromJson(Map<String, dynamic> j) => ReaderBookmark(
        id: j['id'] as String,
        charOffset: j['charOffset'] as int,
        section: (j['section'] as String?) ?? '',
        excerpt: (j['excerpt'] as String?) ?? '',
        createdAt:
            DateTime.tryParse((j['createdAt'] as String?) ?? '') ??
                DateTime.now(),
      );
}

/// Saves bookmarks on the device, one list per book.
class BookmarkStore {
  static String _key(String bookId) => 'epub_bookmarks_$bookId';

  static Future<List<ReaderBookmark>> load(String bookId) async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_key(bookId));
    if (raw == null || raw.isEmpty) return [];
    try {
      final list = jsonDecode(raw) as List;
      return list
          .map((e) =>
              ReaderBookmark.fromJson(Map<String, dynamic>.from(e as Map)))
          .toList();
    } catch (_) {
      return [];
    }
  }

  static Future<void> save(
    String bookId,
    List<ReaderBookmark> bookmarks,
  ) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(
      _key(bookId),
      jsonEncode(bookmarks.map((b) => b.toJson()).toList()),
    );
  }
}