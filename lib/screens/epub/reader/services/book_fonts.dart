import 'dart:typed_data';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

class FontFace {
  final String family;
  final String file; // lowercase file name
  final bool bold;
  final bool italic;
  const FontFace(this.family, this.file, this.bold, this.italic);
}

/// Fonts that ship inside the epub, registered at runtime.
class BookFonts {
  static final Map<String, Map<String, String>> _variants = {};
  static final Set<String> _registered = {};

  /// The book's own body font (CSS name), if it has one.
  static String? defaultRaw;

  static String norm(String s) =>
      s.toLowerCase().replaceAll(RegExp(r'[^a-z0-9]'), '');

  static Future<void> load(
    List<FontFace> faces,
    Map<String, Uint8List> files,
  ) async {
    _variants.clear();
    for (final f in faces) {
      final bytes = files[f.file];
      if (bytes == null) continue;
      final key = norm(f.family);
      final vk = '${f.bold ? 'b' : ''}${f.italic ? 'i' : ''}';
      final name = 'epub_${key}_${vk}_${bytes.length}';
      try {
        if (_registered.add(name)) {
          final loader = FontLoader(name)
            ..addFont(Future.value(bytes.buffer.asByteData()));
          await loader.load();
        }
        (_variants[key] ??= {})[vk] = name;
      } catch (e) {
        _registered.remove(name);
        debugPrint('FONT LOAD FAILED ${f.family} (${f.file}): $e');
      }
    }
  }

  /// A registered font for a CSS font-family list, or null.
  static String? resolve(String raw, {bool bold = false, bool italic = false}) {
    for (final part in raw.split(',')) {
      final k = norm(part);
      if (k.isEmpty) continue;
      final v = _variants[k];
      if (v == null) continue;
      final exact = '${bold ? 'b' : ''}${italic ? 'i' : ''}';
      for (final c in <String>[exact, bold ? 'b' : '', italic ? 'i' : '', '']) {
        final hit = v[c];
        if (hit != null) return hit;
      }
      if (v.isNotEmpty) return v.values.first;
    }
    return null;
  }

  /// A Google font to stand in for names we don't have the file for.
  static String? googleFallback(String raw) {
    final r = raw.toLowerCase();
    if (RegExp(r'courier|typewriter|monospace|mono\b|consolas|monaco|elite')
        .hasMatch(r)) {
      return 'Courier Prime';
    }
    if (RegExp(r'cursive|script|hand|brush|marker|chalk').hasMatch(r)) {
      return 'Caveat';
    }
    return null;
  }
}