import 'dart:convert';
import 'dart:math' as math;
import 'dart:typed_data';

import '../models/reader_models.dart';

// Two people's EPUBs of the same book are never quite the same file: shops add
// their own pages, watermarks and punctuation. Comments are saved as "from
// character 1200 to 1260", so each copy needs its own numbers.
//
//  * TextMap: landmarks of the club's text. Made on the phone of whoever adds
//    the book and kept on the server. It holds hashes, not the text itself.
//  * CopyMap: lines up someone's own copy with those landmarks. It says how
//    much of the club's text is in the copy, and turns positions of one into
//    positions of the other.

/// All the text of a book, counted the way the reader counts characters.
String bookText(ParsedBook book) {
  final out = StringBuffer();
  for (final c in book.chapters) {
    for (final b in c.blocks) {
      out
        ..write(b.text)
        ..write('\n');
    }
  }
  return out.toString();
}

// A word. Chinese and Japanese have no spaces, so there each sign is one.
final _word = RegExp(
  r'[\p{Script=Han}\p{Script=Hiragana}\p{Script=Katakana}]|[\p{L}\p{M}\p{N}]+',
  unicode: true,
);

const _mask = 0xFFFFFFFF;

int _hashWord(String w) {
  var h = 0x811C9DC5;
  for (final c in w.toLowerCase().codeUnits) {
    h = ((h ^ c) * 0x01000193) & _mask;
  }
  return h;
}

/// Changes whenever anything in the text does.
String _hashText(String text) {
  var a = 0x811C9DC5, b = 5381;
  for (final c in text.codeUnits) {
    a = ((a ^ c) * 0x01000193) & _mask;
    b = (b * 33 + c) & _mask;
  }
  return '${a.toRadixString(16)}-${b.toRadixString(16)}-${text.length}';
}

class TextMap {
  /// How many words in a row make a landmark.
  static const _run = 6;

  /// Enough to stay within a paragraph everywhere, and still small to send.
  static const _wanted = 6000;

  final String hash;
  final int length; // characters
  final int every; // one in this many runs of words is a landmark
  final Map<int, int> marks; // hash -> position; only those that occur once

  const TextMap._(this.hash, this.length, this.every, this.marks);

  factory TextMap.of(String text) => TextMap._build(text, null);

  factory TextMap._build(String text, int? every) {
    final words = <int>[];
    final starts = <int>[];
    for (final m in _word.allMatches(text)) {
      words.add(_hashWord(m.group(0)!));
      starts.add(m.start);
    }
    // both copies have to pick by the same rule, so a copy follows the club's
    final step = every ?? math.max(1, words.length ~/ _wanted);

    final marks = <int, int>{};
    final repeated = <int>{};
    for (var i = 0; i + _run <= words.length; i++) {
      var h = 17;
      for (var j = i; j < i + _run; j++) {
        h = (h * 0x01000193 + words[j]) & _mask;
        h ^= h >> 15;
      }
      if (h % step != 0) continue;
      if (marks.containsKey(h)) {
        repeated.add(h);
      } else {
        marks[h] = starts[i];
      }
    }
    repeated.forEach(marks.remove);
    return TextMap._(_hashText(text), text.length, step, marks);
  }

  bool get isEmpty => marks.isEmpty;

  Map<String, dynamic> toJson() {
    final list = Uint32List(marks.length * 2);
    var i = 0;
    marks.forEach((h, at) {
      list[i++] = h;
      list[i++] = at;
    });
    return {
      'v': 1,
      'hash': hash,
      'length': length,
      'every': every,
      'marks': base64Encode(list.buffer.asUint8List()),
    };
  }

  factory TextMap.fromJson(Map<String, dynamic> j) {
    final bytes = Uint8List.fromList(base64Decode(j['marks'] as String));
    final list = bytes.buffer.asUint32List();
    return TextMap._(
      j['hash'] as String,
      j['length'] as int,
      j['every'] as int,
      {for (var i = 0; i + 1 < list.length; i += 2) list[i]: list[i + 1]},
    );
  }
}

class CopyMap {
  /// How much of the club's text is in this copy, 0..1.
  final double match;

  /// Tells one text from another.
  final String hash;
  final String clubHash;
  final int clubLength;
  final int copyLength;

  // the landmarks both have, in reading order, with the two ends of the book
  final List<int> _club;
  final List<int> _copy;
  final String _text; // this copy, with simple quotes and dashes

  const CopyMap._(this.match, this.hash, this.clubHash, this.clubLength,
      this.copyLength, this._club, this._copy, this._text);

  /// The copy is the club's own file: every position is the same.
  factory CopyMap.same(String text) {
    final hash = _hashText(text);
    return CopyMap._(1, hash, hash, text.length, text.length, const [],
        const [], '');
  }

  factory CopyMap.align(TextMap club, String text) {
    if (_hashText(text) == club.hash) return CopyMap.same(text);

    final mine = TextMap._build(text, club.every);
    final pairs = [
      for (final e in club.marks.entries)
        if (mine.marks[e.key] case final at?) (e.value, at),
    ]..sort((a, b) => a.$1.compareTo(b.$1));

    // the longest series that moves forward in both copies
    final tails = <int>[]; // index into pairs of the best end, per length
    final before = List.filled(pairs.length, -1);
    for (var i = 0; i < pairs.length; i++) {
      var lo = 0, hi = tails.length;
      while (lo < hi) {
        final mid = (lo + hi) >> 1;
        if (pairs[tails[mid]].$2 < pairs[i].$2) {
          lo = mid + 1;
        } else {
          hi = mid;
        }
      }
      if (lo > 0) before[i] = tails[lo - 1];
      lo == tails.length ? tails.add(i) : tails[lo] = i;
    }
    final kept = <(int, int)>[];
    for (var i = tails.isEmpty ? -1 : tails.last; i >= 0; i = before[i]) {
      kept.add(pairs[i]);
    }
    final line = [
      (0, 0),
      ...kept.reversed.where((p) =>
          p.$1 > 0 &&
          p.$2 > 0 &&
          p.$1 < club.length &&
          p.$2 < text.length),
      (club.length, text.length),
    ];

    return CopyMap._(
      club.marks.isEmpty ? 0 : kept.length / club.marks.length,
      mine.hash,
      club.hash,
      club.length,
      text.length,
      [for (final p in line) p.$1],
      [for (final p in line) p.$2],
      _plain(text),
    );
  }

  bool get isSame => _club.isEmpty;

  int toCopy(int clubAt) => isSame
      ? clubAt
      : _move(clubAt, _club, _copy);

  int toClub(int copyAt) => isSame
      ? copyAt
      : _move(copyAt, _copy, _club);

  static int _move(int at, List<int> from, List<int> to) {
    if (at <= 0) return 0;
    if (at >= from.last) return to.last;
    var lo = 0, hi = from.length - 1;
    while (hi - lo > 1) {
      final mid = (lo + hi) >> 1;
      from[mid] <= at ? lo = mid : hi = mid;
    }
    final gap = from[hi] - from[lo], other = to[hi] - to[lo];
    final step = at - from[lo];
    return to[lo] + (gap == other ? step : (step * other / gap).round());
  }

  /// Where a passage of the club's text is in this copy. Between landmarks the
  /// copies can differ by a few characters, so the words themselves decide.
  ({int start, int end}) locate(int start, int end, String quote) {
    if (isSame) return (start: start, end: end);
    final at = toCopy(start);
    final words = _plain(quote);
    if (words.trim().isNotEmpty) {
      final whole = _nearest(words, at);
      if (whole != null) return (start: whole, end: whole + words.length);
      // one changed character shouldn't lose a long passage
      if (words.length > 40) {
        final first = _nearest(words.substring(0, 30), at);
        if (first != null) {
          return (
            start: first,
            end: math.min(first + words.length, copyLength),
          );
        }
      }
    }
    return (
      start: at,
      end: math.max(at + 1, math.min(toCopy(end), at + 2 * (end - start))),
    );
  }

  int? _nearest(String words, int at) {
    const reach = 3000;
    final last = math.min(at + reach, _text.length);
    int? best;
    var i = _text.indexOf(words, math.max(0, at - reach));
    while (i != -1 && i <= last) {
      if (best == null || (i - at).abs() < (best - at).abs()) best = i;
      i = _text.indexOf(words, i + 1);
    }
    return best;
  }

  /// Curly or straight quotes, long or short dashes: shops choose their own.
  /// One character stays one character, so positions don't change.
  static String _plain(String s) => s
      .replaceAll(RegExp('[\u2018\u2019\u02BC\u0060\u00B4]'), "'")
      .replaceAll(RegExp('[\u201C\u201D\u201E\u00AB\u00BB]'), '"')
      .replaceAll(RegExp('[\u2010-\u2015\u2212]'), '-');
}
