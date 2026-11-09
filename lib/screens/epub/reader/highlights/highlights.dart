import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

const List<Color> kHighlightColors = [
  Color(0xFFF2C94C), // yellow
  Color(0xFF6FCF97), // green
  Color(0xFF56CCF2), // blue
  Color(0xFFBB6BD9), // purple
  Color(0xFFEB5757), // red
];

Color highlightBackground(int colorIndex) =>
    kHighlightColors[colorIndex % kHighlightColors.length].withOpacity(0.45);

class ReaderHighlight {
  final String id;
  final int start; // character range in the whole book: [start, end)
  final int end;
  final int colorIndex;
  final String text;
  final String? note;
  final DateTime createdAt;

  const ReaderHighlight({
    required this.id,
    required this.start,
    required this.end,
    required this.colorIndex,
    required this.text,
    required this.createdAt,
    this.note,
  });

  bool get hasNote => note != null && note!.trim().isNotEmpty;

  ReaderHighlight copyWith({
    String? id,
    int? start,
    int? end,
    int? colorIndex,
    String? text,
    String? note,
    bool clearNote = false,
  }) {
    return ReaderHighlight(
      id: id ?? this.id,
      start: start ?? this.start,
      end: end ?? this.end,
      colorIndex: colorIndex ?? this.colorIndex,
      text: text ?? this.text,
      note: clearNote ? null : (note ?? this.note),
      createdAt: createdAt,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'start': start,
        'end': end,
        'color': colorIndex,
        'text': text,
        'note': note,
        'createdAt': createdAt.toIso8601String(),
      };

  factory ReaderHighlight.fromJson(Map<String, dynamic> j) => ReaderHighlight(
        id: j['id'] as String,
        start: j['start'] as int,
        end: j['end'] as int,
        colorIndex: (j['color'] as int?) ?? 0,
        text: (j['text'] as String?) ?? '',
        note: j['note'] as String?,
        createdAt:
            DateTime.tryParse((j['createdAt'] as String?) ?? '') ??
                DateTime.now(),
      );
}

/// Adds a highlight. Anything it overlaps is trimmed, split or replaced,
/// so highlights never stack on top of each other.
List<ReaderHighlight> applyHighlight(
  List<ReaderHighlight> existing,
  ReaderHighlight added,
) {
  final out = <ReaderHighlight>[];

  for (final e in existing) {
    if (e.end <= added.start || e.start >= added.end) {
      out.add(e); // no overlap
      continue;
    }
    if (e.start < added.start) {
      final len = (added.start - e.start).clamp(0, e.text.length);
      out.add(e.copyWith(
        end: added.start,
        text: e.text.substring(0, len),
      ));
    }
    if (e.end > added.end) {
      final from = (added.end - e.start).clamp(0, e.text.length);
      out.add(e.copyWith(
        id: '${e.id}b',
        start: added.end,
        text: e.text.substring(from),
        clearNote: true, // the note stays with the first piece
      ));
    }
  }

  out.add(added);
  return out;
}

/// Saves highlights on the device, one list per book.
class HighlightStore {
  static String _key(String bookId) => 'epub_highlights_$bookId';

  static Future<List<ReaderHighlight>> load(String bookId) async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_key(bookId));
    if (raw == null || raw.isEmpty) return [];
    try {
      final list = jsonDecode(raw) as List;
      return list
          .map((e) =>
              ReaderHighlight.fromJson(Map<String, dynamic>.from(e as Map)))
          .toList();
    } catch (_) {
      return [];
    }
  }

  static Future<void> save(
    String bookId,
    List<ReaderHighlight> highlights,
  ) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(
      _key(bookId),
      jsonEncode(highlights.map((h) => h.toJson()).toList()),
    );
  }
}