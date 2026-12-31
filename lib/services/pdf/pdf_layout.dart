import 'dart:math' as math;

// A PDF doesn't know what a paragraph is. It only says which letter goes where
// on which page. This file puts the book back together: letters into lines,
// lines into paragraphs that go on across pages, without the page numbers and
// the titles above every page, and paragraphs into chapters.

class PdfLine {
  final String text;
  final double left, right;
  final double base; // where the letters stand; up is more
  final double size; // how tall the font is
  final bool bold;
  const PdfLine(this.text, this.left, this.right, this.base, this.size,
      {this.bold = false});

  PdfLine copyWith({String? text, double? left, double? right}) => PdfLine(
      text ?? this.text, left ?? this.left, right ?? this.right, base, size,
      bold: bold);
}

class PdfPageLines {
  final List<PdfLine> lines;
  const PdfPageLines(this.lines);
}

class PdfOutlineItem {
  final String title;
  final int page; // from 0
  final int level; // from 0
  final double? y;
  const PdfOutlineItem(this.title, this.page, this.level, {this.y});
}

class PdfBlock {
  final String text;
  final bool heading;
  const PdfBlock(this.text, {this.heading = false});
}

class PdfChapter {
  final String title;
  final int level; // 1 belongs to the 0 before it
  final List<PdfBlock> blocks;
  const PdfChapter(this.title, this.level, this.blocks);
}

// ---------------------------------------------------------------- letters

const _joined = {
  0xFB00: 'ff', 0xFB01: 'fi', 0xFB02: 'fl', 0xFB03: 'ffi', 0xFB04: 'ffl', //
  0xFB05: 'st', 0xFB06: 'st',
};

/// A word cut in two at the end of a line. PDFium marks some with this.
const _cut = '\u0002';

/// Letters whose meaning the PDF doesn't give: a sign that it can't be copied.
bool isUnknownLetter(int c) =>
    c == 0xFFFD || c == 0xFFFE || (c >= 0xE000 && c <= 0xF8FF);

/// One line of text without anything an EPUB can't hold.
String cleanText(String s) => s
    .replaceAll(RegExp('[\u0000-\u001F\u007F-\u009F\uFFFE\uFFFF]'), ' ')
    .replaceAll(RegExp('[\u00AD\u200B\uFEFF]'), '')
    .replaceAll(RegExp(r'\s+'), ' ')
    .trim();

/// Puts letters into lines, in the order they come.
class LineBuilder {
  final _done = <PdfLine>[];
  final _text = StringBuffer();
  final _word = <(String, double)>[]; // letters and where they start
  final _bases = <double>[], _sizes = <double>[];
  double _left = 0, _right = 0;
  int _bold = 0;
  bool _space = false;

  void add(int code,
      {required double left,
      required double right,
      required double base,
      required double size,
      bool bold = false}) {
    if (_bases.isNotEmpty) {
      final away = (base - _bases.last).abs();
      if (away > math.max(size, _sizes.last) * 0.7) newLine();
    }
    if (_bases.isEmpty) {
      _left = left;
      _right = right;
    } else {
      _left = math.min(_left, left);
      _right = math.max(_right, right);
    }
    if (_space) {
      _endWord();
      if (_text.isNotEmpty) _text.write(' ');
    }
    _space = false;
    if (_joined[code] case final letters?) {
      _word.add((letters, left));
    } else if (code == 0xAD || code == 0xFFFE) {
      _word.add((_cut, left));
    } else if (code >= 32 || code == 2) {
      _word.add((String.fromCharCode(code), left));
    }
    _bases.add(base);
    _sizes.add(size);
    if (bold) _bold++;
  }

  void space() => _space = true;

  /// Some PDFs give Arabic words back to front. Then the first letter isn't
  /// the one furthest to the right.
  void _endWord() {
    if (_word.isEmpty) return;
    final arabic = [
      for (final (i, (letter, _)) in _word.indexed)
        if (_rtlLetter.hasMatch(letter)) i,
    ];
    if (arabic.length > 1 &&
        arabic.length * 2 > _word.length &&
        _word[arabic.first].$2 < _word[arabic.last].$2) {
      final first = arabic.first, last = arabic.last + 1; // not the full stop
      final turned = <(String, double)>[];
      for (var end = last; end > first;) {
        // letters drawn as one shape are in the right order already
        var start = end - 1;
        while (start > first && (_word[start - 1].$2 - _word[start].$2).abs() < 0.01) {
          start--;
        }
        turned.addAll(_word.getRange(start, end));
        end = start;
      }
      _word.replaceRange(first, last, turned);
    }
    // lam and alef are one shape, and some PDFs name them the wrong way round
    for (var i = 1; i < _word.length; i++) {
      final (a, atA) = _word[i - 1];
      final (b, atB) = _word[i];
      if (b == 'ل' && 'اأإآ'.contains(a) && (atA - atB).abs() < 0.01) {
        _word[i - 1] = (b, atA);
        _word[i] = (a, atB);
      }
    }
    for (final (letter, _) in _word) {
      _text.write(letter);
    }
    _word.clear();
  }

  void newLine() {
    _space = false;
    if (_bases.isEmpty) return;
    _endWord();
    var text = _text.toString().trim();
    // the full stop at the far left of an Arabic line can come first
    if (RegExp('^[.،؛؟!:]+(?=[\u0600-\u06FF])').firstMatch(text) case final m?) {
      text = text.substring(m.end) + m.group(0)!;
    }
    _bases.sort();
    _sizes.sort();
    final line = PdfLine(text, _left, _right, _bases[_bases.length ~/ 2],
        // some fonts only tell how tall each letter is, so trust the tall ones
        _sizes[_sizes.length * 9 ~/ 10],
        bold: _bold * 2 > _sizes.length);
    _bold = 0;
    _text.clear();
    _bases.clear();
    _sizes.clear();
    if (text.isEmpty) return;

    final before = _done.lastOrNull;
    if (before != null && _sameLine(before, line)) {
      _done.last = before.copyWith(
          text: '${before.text} ${line.text}', right: line.right);
    } else if (before != null && _bigFirstLetter(before, line)) {
      _done.last = line.copyWith(text: before.text + line.text);
    } else {
      _done.add(line);
    }
  }

  static bool _sameLine(PdfLine a, PdfLine b) {
    final size = math.max(a.size, b.size);
    return (a.base - b.base).abs() < size * 0.3 &&
        b.left >= a.right - 1 &&
        b.left - a.right < size * 2.5;
  }

  /// The tall letter some chapters start with stands beside several lines.
  static bool _bigFirstLetter(PdfLine a, PdfLine b) =>
      a.text.length == 1 &&
      _isLetter(a.text) &&
      a.size > b.size * 1.6 &&
      b.left >= a.right - 2 &&
      b.left - a.right < b.size &&
      b.base > a.base + b.size * 0.3 &&
      b.base < a.base + a.size;

  List<PdfLine> finish() {
    newLine();
    return _done;
  }
}

// ------------------------------------------------------------------- book

final _letter = RegExp(r'\p{L}', unicode: true);
final _lower = RegExp(r'^\p{Ll}', unicode: true);
bool _isLetter(String s) => _letter.hasMatch(s);

final _rtlLetter = RegExp('[\u0590-\u08FF\uFB1D-\uFDFF\uFE70-\uFEFC]');

/// Is this mostly Arabic, Hebrew or another language written from the right?
bool isRightToLeft(List<PdfPageLines> pages) {
  var rtl = 0, all = 0;
  for (final p in pages) {
    for (final l in p.lines) {
      rtl += _rtlLetter.allMatches(l.text).length;
      all += _letter.allMatches(l.text).length;
    }
  }
  return rtl * 2 > all;
}

final _ended = RegExp('[.!?:;…؟۔]["\'”’»)\\]]*\\d{0,3}\$');
final _bullet = RegExp(r'^[•◦▪●■‣∙·*]\s*\S');
final _numbered = RegExp(r'^\(?(\d{1,3}|[a-zA-Z])[.)]\s');

const _numberWord = '(one|two|three|four|five|six|seven|eight|nine|ten|eleven|'
    'twelve|thirteen|fourteen|fifteen|sixteen|seventeen|eighteen|nineteen|'
    '(twenty|thirty|forty|fifty|sixty|seventy|eighty|ninety)'
    '([ -](one|two|three|four|five|six|seven|eight|nine))?|'
    'first|second|third|fourth|fifth|sixth|last|the \\w+)';
final _chapterLine = RegExp(
    '^((chapter|part|book|volume|act|letter|appendix)\\s+'
    '(\\d+|[ivxlc]+|$_numberWord|[a-h])(?![\\w\'’-])|'
    '(prologue|epilogue|introduction|preface|foreword|acknowledge?ments|'
    'afterword|dedication|about the authors?|bibliography|glossary)\\W*\$|'
    '(الفصل|الباب|الجزء)\\s+\\S+|(مقدمة|المقدمة|تمهيد|خاتمة|الخاتمة)\\W*\$)',
    caseSensitive: false,
    unicode: true);

bool _saysChapter(String text) =>
    text.length <= 90 &&
    _chapterLine.hasMatch(text) &&
    !text.endsWith(',') &&
    !(text.endsWith('.') && text.split(' ').length > 9);

final _volumeLine =
    RegExp('^(part|book|volume|act|الجزء)\\s', caseSensitive: false, unicode: true);

/// A line in the list of contents: a title and the page it is on.
final _contentsLine = RegExp(r'(\.\s?){4,}\s*[\divxlc]+$|\s\d{1,4}$');

/// A line that knows the text column it stands in.
class _Line {
  final PdfLine at;
  final int page;
  final double colLeft, colRight;
  final int column;
  _Line(this.at, this.page, this.column, this.colLeft, this.colRight);

  String get text => at.text;
}

class _Para {
  final List<_Line> lines;
  final bool heading;
  final String text;
  const _Para(this.lines, this.text, this.heading);

  int get page => lines.first.page;
  double get size => lines.first.at.size;
}

/// The whole book. [fallbackTitle] names a book in which no chapters are found.
List<PdfChapter> layOutBook(
  List<PdfPageLines> pages,
  List<PdfOutlineItem> outline, {
  required String fallbackTitle,
}) =>
    _Layout(pages, fallbackTitle).run(outline);

class _Layout {
  final List<List<PdfLine>> pages;
  final String fallbackTitle;
  double body = 10; // the size of ordinary text
  double leading = 12; // from one line to the next
  final _words = <String>{};
  bool _cutsWords = true; // does this book break words at the end of a line?

  _Layout(List<PdfPageLines> source, this.fallbackTitle)
      : pages = _facingRight(source);

  /// Right-to-left pages are mirrored, so a line always starts on the left.
  static List<List<PdfLine>> _facingRight(List<PdfPageLines> pages) {
    if (!isRightToLeft(pages)) return [for (final p in pages) [...p.lines]];
    return [
      for (final p in pages)
        [
          for (final l in p.lines)
            PdfLine(l.text, -l.right, -l.left, l.base, l.size,
                bold: l.bold),
        ],
    ];
  }

  List<PdfChapter> run(List<PdfOutlineItem> outline) {
    _dropPageHeaders();
    _measure();
    _collectWords();
    final paras = _paragraphs();
    if (paras.isEmpty) return const [];
    final marked = _fromOutline(paras, outline);
    // one or two bookmarks in a whole book aren't its chapters
    if (marked != null &&
        (pages.length <= 40 ||
            marked.length > math.max(3, pages.length ~/ 60))) {
      return marked;
    }
    final found = _fromHeadings(paras);
    return marked != null && marked.length >= found.length ? marked : found;
  }

  // ---- what stands above and below every page ----

  static final _number = RegExp(r'\d+|\b[ivxlc]+\b', caseSensitive: false);

  static int? _value(String s) {
    final n = int.tryParse(s);
    if (n != null) return n;
    const worth = {'i': 1, 'v': 5, 'x': 10, 'l': 50, 'c': 100};
    var sum = 0, last = 0;
    for (final c in s.toLowerCase().split('').reversed) {
      final v = worth[c]!;
      sum += v < last ? -v : v;
      last = math.max(last, v);
    }
    return sum;
  }

  /// Takes out page numbers and running titles: the same words, or a number
  /// that counts along with the pages, at the same height of nearby pages.
  void _dropPageHeaders() {
    final seen = <String, List<(int, int)>>{};
    final counting = <int, List<(int, int)>>{}; // by page number minus page
    for (final (p, lines) in pages.indexed) {
      final order = [for (var i = 0; i < lines.length; i++) i]
        ..sort((a, b) => lines[b].base.compareTo(lines[a].base));
      final edges = {
        ...order.take(3),
        ...order.skip(math.max(0, order.length - 3)),
      };
      for (final i in edges) {
        final line = lines[i];
        final text = line.text.toLowerCase();
        if (text.length > 120 || !RegExp(r'[\p{L}\p{N}]', unicode: true).hasMatch(text)) {
          continue;
        }
        if (_isLetter(text)) {
          seen.putIfAbsent('= $text', () => []).add((p, i));
        }
        for (final m in _number.allMatches(text)) {
          final v = _value(m.group(0)!)! - p;
          final rest = text.replaceRange(m.start, m.end, '#');
          // short chapters each start on the next page, and they count too
          if (rest != 'page #' && RegExp(r'^\w+ #$').hasMatch(rest)) continue;
          seen.putIfAbsent('$v $rest', () => []).add((p, i));
          final outside = m.start == 0 || m.end == text.length;
          if (outside) {
            counting.putIfAbsent(v, () => []).add((p, i));
          }
        }
      }
    }
    final drop = <(int, int)>{};
    double base((int, int) at) => pages[at.$1][at.$2].base;
    // "12 The first chapter", then "14 The second chapter"
    for (final places in counting.values) {
      for (final a in places) {
        final alike = {
          for (final b in places)
            if ((b.$1 - a.$1).abs() <= 10 && (base(a) - base(b)).abs() < 4) b.$1,
        };
        if (alike.length >= 3) drop.add(a);
      }
    }
    for (final MapEntry(:key, value: places) in seen.entries) {
      // a bare number that counts along needs less proof
      final bare = RegExp(r'^-?\d+ \W*(page )?#\W*$').hasMatch(key);
      if (places.length < (bare ? 2 : 3)) continue;
      for (final a in places) {
        final near = places.any((b) =>
            b.$1 != a.$1 &&
            (b.$1 - a.$1).abs() <= 3 &&
            (base(a) - base(b)).abs() < 4);
        if (near) drop.add(a);
      }
    }
    for (final (p, lines) in pages.indexed) {
      pages[p] = [
        for (final (i, l) in lines.indexed)
          if (!drop.contains((p, i))) l,
      ];
    }
  }

  // ---- measuring ----

  static double _common(Map<double, int> counts, double otherwise) =>
      counts.isEmpty
          ? otherwise
          : counts.entries.reduce((a, b) => b.value > a.value ? b : a).key;

  static double _half(double v) => (v * 2).round() / 2;

  void _measure() {
    final sizes = <double, int>{};
    for (final l in pages.expand((p) => p)) {
      sizes.update(_half(l.size), (n) => n + l.text.length,
          ifAbsent: () => l.text.length);
    }
    body = _common(sizes, body);
    final gaps = <double, int>{};
    for (final p in pages) {
      for (var i = 1; i < p.length; i++) {
        final gap = p[i - 1].base - p[i].base;
        if (_isBody(p[i]) &&
            _isBody(p[i - 1]) &&
            gap > body * 0.6 &&
            gap < body * 3) {
          gaps.update(_half(gap), (n) => n + 1, ifAbsent: () => 1);
        }
      }
    }
    leading = _common(gaps, body * 1.1);
  }

  bool _isBody(PdfLine l) => (l.size / body - 1).abs() < 0.08;

  static final _word = RegExp(r"[\p{L}\p{M}]+(-[\p{L}\p{M}]+)*", unicode: true);

  void _collectWords() {
    for (final l in pages.expand((p) => p)) {
      final all = _word.allMatches(l.text).toList();
      for (final (i, m) in all.indexed) {
        // the ends of a line can be half a word
        if (i == 0 || i == all.length - 1) continue;
        _words.add(m.group(0)!.toLowerCase());
      }
    }
    // Words with a hyphen of their own end lines too. If hardly any of them is
    // a known word without it, all of them have their own.
    var ends = 0, known = 0;
    for (final p in pages) {
      for (var i = 1; i < p.length; i++) {
        final (a, b) = (p[i - 1].text, p[i].text);
        if (a.endsWith(_cut)) return;
        if (!_cutWord.hasMatch(a) || !_lower.hasMatch(b)) continue;
        ends++;
        if (_words.contains(_halves(a, b).join())) known++;
      }
    }
    _cutsWords = ends < 5 || known > ends * 0.15;
  }

  static List<String> _halves(String line, String next) => [
        _word
            .allMatches(line.substring(0, line.length - 1))
            .last
            .group(0)!
            .toLowerCase(),
        _word.firstMatch(next)!.group(0)!.toLowerCase(),
      ];

  // ---- columns ----

  static double _percentile(List<double> sorted, double at) =>
      sorted[((sorted.length - 1) * at).round()];

  /// Where the text starts and ends on every page.
  List<_Line> _inColumns() {
    final parts = <(int page, int column, List<PdfLine> lines)>[];
    final columnOf = <PdfLine, int>{};
    for (final (p, lines) in pages.indexed) {
      if (lines.isEmpty) continue;
      final from = lines.map((l) => l.left).reduce(math.min);
      final to = lines.map((l) => l.right).reduce(math.max);
      final middle = (from + to) / 2;
      final slack = (to - from) * 0.03;
      final first = lines.where((l) => l.right < middle + slack).toList();
      final second = lines.where((l) => l.left > middle - slack).toList();
      final wide = lines.length * 0.3;
      if (lines.length >= 16 && first.length > wide && second.length > wide &&
          first.length + second.length > lines.length * 0.85) {
        for (final l in second) {
          columnOf[l] = 1;
        }
        parts
          ..add((p, 0, [for (final l in lines) if (columnOf[l] != 1) l]))
          ..add((p, 1, second));
      } else {
        parts.add((p, 0, lines));
      }
    }

    // full pages tell how wide the text is, for pages with only a few lines
    final measured = <(int, int), (double, double)>{};
    final widths = <double>[];
    for (final (p, c, lines) in parts) {
      final text = lines.where(_isBody).toList();
      final use = text.length >= 3 ? text : lines;
      final lefts = <double, int>{};
      for (final l in use) {
        lefts.update(l.left.roundToDouble(), (n) => n + 1, ifAbsent: () => 1);
      }
      final often = [
        for (final e in lefts.entries)
          if (e.value >= 2) e.key,
      ];
      final left = (often.isEmpty ? lefts.keys : often).reduce(math.min);
      final rights = [for (final l in use) l.right]..sort();
      final right = _percentile(rights, 0.95);
      measured[(p, c)] = (left, right);
      if (use.length >= 12) widths.add(right - left);
    }
    widths.sort();
    final width = widths.isEmpty ? null : _percentile(widths, 0.5);

    final out = <_Line>[];
    for (final (p, lines) in pages.indexed) {
      for (final l in lines) {
        final c = columnOf[l] ?? 0;
        var (left, right) = measured[(p, c)]!;
        if (width != null && right - left < width * 0.93) right = left + width;
        out.add(_Line(l, p, c, left, right));
      }
    }
    return out;
  }

  // ---- paragraphs ----

  List<_Para> _paragraphs() {
    final lines = _inColumns();
    final notes = _footnotes(lines);
    final out = <_Para>[];
    var now = <_Line>[];
    var waiting = <_Line>[]; // footnotes, until the paragraph is complete

    void close() {
      if (now.isNotEmpty) out.add(_para(now));
      now = [];
      if (waiting.isEmpty) return;
      final small = waiting;
      waiting = [];
      for (final l in small) {
        if (now.isNotEmpty &&
            (_numbered.hasMatch(l.text) ||
                RegExp(r'^[\d*†‡]').hasMatch(l.text) ||
                _breaks(now, l, const []))) {
          out.add(_para(now));
          now = [];
        }
        now.add(l);
      }
      out.add(_para(now));
      now = [];
    }

    final main = [for (final l in lines) if (!notes.contains(l)) l];
    var n = 0;
    final noteList = [for (final l in lines) if (notes.contains(l)) l];
    for (final (i, line) in main.indexed) {
      if (now.isNotEmpty) {
        // notes of the pages that are behind us
        while (n < noteList.length && noteList[n].page < line.page) {
          waiting.add(noteList[n++]);
        }
        final around = main.sublist(
            math.max(0, i - 3), math.min(main.length, i + 4));
        if (_breaks(now, line, around)) close();
      }
      now.add(line);
    }
    waiting.addAll(noteList.skip(n));
    close();
    return out;
  }

  /// Small text at the bottom of a page, which would cut a paragraph in two.
  Set<_Line> _footnotes(List<_Line> lines) {
    final out = <_Line>{};
    for (var i = lines.length - 1; i >= 0; i--) {
      final l = lines[i];
      final last = i == lines.length - 1 || lines[i + 1].page != l.page;
      if (l.at.size >= body * 0.92) continue;
      if (last || out.contains(lines[i + 1])) out.add(l);
    }
    // a page with nothing else on it isn't a footnote
    final other = {for (final l in lines) if (!out.contains(l)) l.page};
    return {for (final l in out) if (other.contains(l.page)) l};
  }

  bool _isBig(PdfLine l) => l.size > body * 1.15;

  /// Does [b] start a new paragraph after the lines in [para]?
  bool _breaks(List<_Line> para, _Line b, List<_Line> around) {
    final a = para.last;
    final ratio = a.at.size / b.at.size;
    if (ratio > 1.15 || ratio < 0.87) return true;

    final em = b.at.size * 0.85;
    final gap = a.at.base - b.at.base;
    final sameColumn = a.page == b.page && a.column == b.column && gap > 0;
    final wide = leading * math.max(1, b.at.size / body);

    // a title can take several lines, all in the middle
    if (_isBig(a.at) && _isBig(b.at)) {
      return !sameColumn || gap > b.at.size * 2;
    }
    if (sameColumn && gap > wide * 1.35 + 0.5) return true;
    if (_saysChapter(a.text) && para.length == 1) return true;
    if (_saysChapter(b.text) && _ended.hasMatch(a.text)) return true;

    final cut = _cutWord.hasMatch(a.text);
    if (cut && _lower.hasMatch(b.text)) return false;
    final ended = _ended.hasMatch(a.text);
    if (!sameColumn && !ended && _lower.hasMatch(b.text)) return false;

    if (_bullet.hasMatch(b.text)) return true;
    if (_numbered.hasMatch(b.text) && ended) return true;

    // would the next word have fitted on the line? then it ended on purpose
    final word = b.text.split(' ').first.length;
    final letter = (b.at.right - b.at.left) / math.max(1, b.text.length);
    final right = b.colRight;
    final room = right - a.at.right - (a.colRight - right) - (word + 1) * letter;
    if (room > (ended ? em * 0.7 : em * 4)) return true;

    final indentA = a.at.left - a.colLeft;
    final indentB = b.at.left - b.colLeft;
    final list = _bullet.hasMatch(para.first.text) ||
        _numbered.hasMatch(para.first.text);
    if (list || indentB <= em * 0.6) return false;
    if (indentB - indentA > em * 0.6) return true;
    // both stand back: a quotation, or two paragraphs of one line
    if (indentA - indentB > em * 0.6) return false;
    return around.any((l) =>
        l.page == b.page &&
        l.column == b.column &&
        (l.at.base - b.at.base).abs() < wide * 3.6 &&
        l.at.left - l.colLeft < indentB - em * 0.6);
  }

  static final _cutWord = RegExp('[\\p{L}\\p{M}][-‐$_cut]\$', unicode: true);

  _Para _para(List<_Line> lines) {
    final out = StringBuffer(lines.first.text);
    for (var i = 1; i < lines.length; i++) {
      final next = lines[i].text;
      final all = out.toString();
      final (:text, :space) = _join(all, next);
      if (text != null) {
        out
          ..clear()
          ..write(text);
      }
      if (space) out.write(' ');
      out.write(next);
    }
    final text = cleanText(
        out.toString().replaceAll(RegExp('(?<=\\S)$_cut(?=\\S)'), '')
            // the dots between a title and its page in a list of contents
            .replaceAll(RegExp(r'(\.\s?){5,}'), '… '));
    final big = _isBig(lines.first.at) && text.length < 200;
    return _Para(lines, text, big || _saysChapter(text));
  }

  /// How a line goes on in the next one. [text] is what the line becomes.
  ({String? text, bool space}) _join(String line, String next) {
    if (!_cutWord.hasMatch(line)) {
      // a dash without spaces around it can stand at either end of a line
      final tight = RegExp(r'\S[—–]$').hasMatch(line) ||
          RegExp(r'^[—–]\S').hasMatch(next);
      return (text: null, space: !tight);
    }
    final stem = line.substring(0, line.length - 1);
    final hyphen = (text: '$stem-', space: false);
    if (!_lower.hasMatch(next)) return hyphen;
    final [start, end] = _halves(line, next);
    if (_words.contains('$start$end')) return (text: stem, space: false);
    if (!_cutsWords || _words.contains('$start-$end')) return hyphen;
    // "well-known" broken at its own hyphen: both halves are words
    if (!line.endsWith(_cut) &&
        start.length > 2 &&
        end.length > 2 &&
        _words.contains(start) &&
        _words.contains(end)) {
      return hyphen;
    }
    return (text: stem, space: false);
  }

  // ---- chapters ----

  static String _plain(String s) => s
      .toLowerCase()
      .replaceAll(RegExp(r'[^\p{L}\p{N}]+', unicode: true), '');

  /// The bookmarks someone gave the PDF, if they are any use.
  List<PdfChapter>? _fromOutline(List<_Para> paras, List<PdfOutlineItem> all) {
    if (all.isEmpty) return null;
    // a single bookmark on top is often the book itself
    final counts = <int, int>{};
    for (final o in all) {
      counts.update(o.level, (n) => n + 1, ifAbsent: () => 1);
    }
    final levels = counts.keys.toList()..sort();
    final top =
        levels.firstWhere((l) => counts[l]! >= 2, orElse: () => levels.last);
    final starts = <int, (String, int)>{};
    var from = 0;
    for (final o in all) {
      if (o.level > top + 1) continue;
      final i = _find(paras, o, from);
      if (i == null) continue;
      from = i;
      starts.putIfAbsent(i, () => (o.title, o.level <= top ? 0 : 1));
    }
    return starts.length < 2 ? null : _split(paras, starts);
  }

  int? _find(List<_Para> paras, PdfOutlineItem o, int from) {
    final title = _plain(o.title);
    int? below, first;
    for (var i = from; i < paras.length; i++) {
      final p = paras[i];
      if (p.page < o.page) continue;
      if (p.page > o.page) return below ?? first ?? i;
      first ??= i;
      final y = o.y;
      if (y != null && p.lines.first.at.base <= y + 2) below ??= i;
      final text = _plain(p.text);
      if (text.length < 200 && text.isNotEmpty && title.isNotEmpty) {
        if (text == title ||
            (title.length > 3 && text.endsWith(title)) ||
            (text.length > 3 && title.startsWith(text)) ||
            (p.heading && text.length > 3 && title.contains(text))) {
          return i;
        }
      }
    }
    return below ?? first;
  }

  /// Without bookmarks the page itself has to tell where a chapter starts. The
  /// surest signs come first.
  List<PdfChapter> _fromHeadings(List<_Para> paras) {
    final look = _Look(paras, body: body, leading: leading);
    // the list of contents names every chapter too
    final perPage = <int, int>{};
    for (final p in paras) {
      if (_saysChapter(p.text)) {
        perPage.update(p.page, (n) => n + 1, ifAbsent: () => 1);
      }
    }
    bool usable(_Para p) =>
        p.heading &&
        !_contentsLine.hasMatch(p.text.replaceFirst(_chapterLine, '')) &&
        _isLetter(p.text);
    final named = {
      for (final (i, p) in paras.indexed)
        if (usable(p) && _saysChapter(p.text) && perPage[p.page]! < 3) i,
    };
    // "Volume 1" can stand above all the chapters
    final chapters =
        named.where((i) => !_volumeLine.hasMatch(paras[i].text)).toList();

    var found = _fromContents(paras, look);
    if (found.length < math.max(3, chapters.length)) {
      if (chapters.length >= 2) {
        final sizes = [for (final i in chapters) paras[i].size]..sort();
        final usual = _percentile(sizes, 0.5);
        found = {
          for (final (i, p) in paras.indexed)
            if (usual > body * 1.15 && usable(p) && p.size >= usual * 0.97) i,
        };
      } else {
        found = [
          () => _countingUp(paras, look),
          () => _bigTitles(paras, usable),
          () => _sameLook(paras, look),
          () => look.openings(paras),
        ].map((f) => f()).firstWhere((s) => s.isNotEmpty, orElse: () => {});
      }
    }

    final starts = <int, (String, int)>{};
    for (final (i, p) in paras.indexed) {
      if (!named.contains(i) && !found.contains(i)) continue;
      // "Chapter 1" and the name of the chapter below it are one title
      final before = i - 1;
      if (starts[before] case (final title, _)
          when paras[before].page == p.page &&
              title.length + p.text.length < 120) {
        starts[before] = ('$title: ${p.text}'.replaceAll('::', ':'), 0);
        continue;
      }
      starts[i] = (_titleOf(paras, i, look), 0);
    }
    return _split(paras, starts);
  }

  static String _titleOf(List<_Para> paras, int i, _Look look) {
    final text = paras[i].text;
    final number = _onlyNumber(text);
    if (number != null) {
      final name = RegExp(r'^\W*\d+\W*$').hasMatch(text)
          ? 'Chapter $number'
          : text;
      final next = i + 1 < paras.length ? paras[i + 1] : null;
      return next != null &&
              next.page == paras[i].page &&
              look.titleLike(next) &&
              look.standsOut(i + 1)
          ? '$name: ${next.text}'
          : name;
    }
    if (text.length <= 100) return text;
    return '${text.split(' ').take(6).join(' ')}…';
  }

  static final _contentsTitle = RegExp(
      '^((table of )?contents|المحتويات|الفهرس|فهرس|قائمة المحتويات)\\W*\$',
      caseSensitive: false,
      unicode: true);

  /// The titles in the list of contents, where they come back in the book.
  static Set<int> _fromContents(List<_Para> paras, _Look look) {
    final at = paras.indexWhere((p) => _contentsTitle.hasMatch(p.text));
    if (at < 0) return const {};
    final page = paras[at].page;
    final titles = <String>[];
    for (final p in paras.skip(at + 1)) {
      if (p.page > page + 4) break;
      for (final l in p.lines) {
        final name = _plain(l.text
            .replaceFirst(RegExp(r'[\s.…_·]*\s\d{1,4}\s*$|(\.\s?){3,}.*$'), ''));
        if (name.length > 2) titles.add(name);
      }
    }
    final out = <int>{};
    // a chapter can't come before the last page of the list; its titles come
    // back in the same order
    var from = 0;
    for (var i = at + 1; i < paras.length && from < titles.length; i++) {
      final p = paras[i];
      if (p.page <= page || p.text.length > 150 || !look.standsOut(i)) continue;
      final text = _plain(p.text);
      if (text.length < 3) continue;
      // the list itself goes on: its own lines are not chapters
      if (_contentsLine.hasMatch(p.text) && p.page <= page + 4) continue;
      for (var t = from; t < math.min(titles.length, from + 6); t++) {
        final title = titles[t];
        if (text == title ||
            (title.length > 6 && text.endsWith(title)) ||
            (text.length > 6 && title.endsWith(text))) {
          out.add(i);
          from = t + 1;
          break;
        }
      }
    }
    final span = out.isEmpty ? 0 : paras[out.last].page - paras[out.first].page;
    return out.length >= 3 && span >= out.length ~/ 2 ? out : const {};
  }

  static final _numberWords =
      ('one two three four five six seven eight nine ten eleven twelve thirteen '
              'fourteen fifteen sixteen seventeen eighteen nineteen')
          .split(' ');

  /// The number, if a line is nothing else: "7", "VII", "Seven" or "- 7 -".
  static int? _onlyNumber(String text) {
    final t = text
        .replaceAll(RegExp(r'^[^\p{L}\p{N}]+|[^\p{L}\p{N}]+$', unicode: true), '')
        .toLowerCase();
    if (RegExp(r'^(\d{1,3}|[ivxl]+)$').hasMatch(t)) return _value(t);
    final words = t.split(RegExp(r'[\s-]+'));
    const tens = ['twenty', 'thirty', 'forty', 'fifty', 'sixty', 'seventy'];
    final ten = tens.indexOf(words.first);
    final one = _numberWords.indexOf(words.last) + 1;
    if (words.length == 1) {
      return ten >= 0 ? (ten + 2) * 10 : (one > 0 ? one : null);
    }
    return words.length == 2 && ten >= 0 && one > 0 && one < 10
        ? (ten + 2) * 10 + one
        : null;
  }

  /// Chapters that are called 1, 2, 3 and nothing else.
  static Set<int> _countingUp(List<_Para> paras, _Look look) {
    final out = <int>{};
    var next = 1;
    for (final (i, p) in paras.indexed) {
      if (p.text.length > 20 || _onlyNumber(p.text) != next) continue;
      if (!look.standsOut(i)) continue;
      out.add(i);
      next++;
    }
    return out.length >= 3 &&
            paras[out.last].page - paras[out.first].page >= out.length
        ? out
        : const {};
  }

  /// The biggest titles that come back.
  Set<int> _bigTitles(List<_Para> paras, bool Function(_Para) usable) {
    final pagesOf = <double, Set<int>>{};
    for (final p in paras) {
      if (usable(p) && _isBig(p.lines.first.at)) {
        pagesOf.putIfAbsent(_half(p.size), () => {}).add(p.page);
      }
    }
    final often = [
      for (final e in pagesOf.entries)
        if (e.value.length >= 3) e.key,
    ];
    if (often.isEmpty) return const {};
    final atLeast = often.reduce(math.max) - 0.3;
    return {
      for (final (i, p) in paras.indexed)
        if (usable(p) && p.size >= atLeast) i,
    };
  }

  /// Titles as small as the text, told by looking alike: bold, in capitals or
  /// in the middle, and most of them where a new page was started.
  Set<int> _sameLook(List<_Para> paras, _Look look) {
    final groups = <Object, List<int>>{};
    for (final (i, p) in paras.indexed) {
      if (!look.titleLike(p) || !look.standsOut(i)) continue;
      groups.putIfAbsent(look.style(p), () => []).add(i);
    }
    Set<int> best = const {};
    var most = 0.0;
    for (final group in groups.values) {
      final onPages = {for (final i in group) paras[i].page};
      if (onPages.length < 3 || pages.length / group.length < 2) continue;
      final opening = group.where(look.opens).length / group.length;
      final p = paras[group.first];
      final score = opening * 3 +
          (look.isBold(p) ? 1 : 0) +
          (look.isCentered(p) ? 0.5 : 0) +
          (look.isCapitals(p) ? 0.5 : 0);
      // plain lines with room around them are only titles on a new page
      if (opening < 0.5 && !look.isBold(p) && !look.isCapitals(p)) continue;
      if (score > most) {
        most = score;
        best = group.toSet();
      }
    }
    return best;
  }

  List<PdfChapter> _split(List<_Para> paras, Map<int, (String, int)> starts) {
    final out = <PdfChapter>[];
    var blocks = <PdfBlock>[];
    var title = starts.isEmpty ? fallbackTitle : 'Beginning';
    var level = 0;
    void close() {
      if (blocks.isNotEmpty) out.add(PdfChapter(title, level, blocks));
    }

    for (final (i, p) in paras.indexed) {
      final start = starts[i];
      if (start != null) {
        close();
        blocks = [];
        (title, level) = start;
      }
      if (p.text.isEmpty) continue;
      blocks.add(PdfBlock(p.text,
          heading: p.heading || (start != null && p.text.length < 90)));
    }
    close();
    return out;
  }
}

/// How paragraphs stand on their pages: what a reader sees at a glance.
class _Look {
  final List<_Para> paras;
  final double body, leading;
  final _opens = <int>{}; // first on a page that was started for them
  final _room = <int>{}; // with more room above than usual
  bool _boldBook = false;

  _Look(this.paras, {required this.body, required this.leading}) {
    final top = <int, double>{}, bottom = <int, double>{};
    var bold = 0, all = 0;
    for (final p in paras) {
      for (final l in p.lines) {
        final (page, base) = (l.page, l.at.base);
        top[page] = math.max(top[page] ?? base, base);
        // small notes at the bottom don't make a page full
        if (l.at.size > body * 0.92) {
          bottom[page] = math.min(bottom[page] ?? base, base);
        }
        all += l.text.length;
        if (l.at.bold) bold += l.text.length;
      }
    }
    _boldBook = bold * 2 > all;
    if (top.isEmpty) return;
    final tops = top.values.toList()..sort();
    final bottoms = bottom.values.toList()..sort();
    final usualTop = tops[(tops.length - 1) * 3 ~/ 4];
    final usualBottom =
        bottoms.isEmpty ? 0.0 : bottoms[(bottoms.length - 1) ~/ 4];

    for (var i = 0; i < paras.length; i++) {
      final first = paras[i].lines.first;
      final before = i == 0 ? null : paras[i - 1].lines.last;
      if (before == null || before.page != first.page) {
        _room.add(i);
        final ended = bottom[before?.page];
        final next = i + 1 < paras.length ? paras[i + 1].lines.first : null;
        final last = paras[i].lines.last;
        final roomBelow = titleLike(paras[i]) &&
            next != null &&
            next.page == last.page &&
            last.at.base - next.at.base > leading * 1.4;
        if (before == null ||
            roomBelow ||
            first.page > before.page + 1 ||
            (ended != null && ended > usualBottom + leading * 4) ||
            first.at.base < usualTop - leading * 2.5) {
          _opens.add(i);
        }
      } else if (before.at.base - first.at.base > leading * 1.6 ||
          before.at.base < first.at.base) {
        _room.add(i);
      }
    }
  }

  bool opens(int i) => _opens.contains(i);
  bool isBold(_Para p) => !_boldBook && p.lines.every((l) => l.at.bold);
  bool isCapitals(_Para p) =>
      _isLetter(p.text) &&
      p.text == p.text.toUpperCase() &&
      p.text != p.text.toLowerCase();

  bool isCentered(_Para p) => p.lines.every((l) {
        final left = l.at.left - l.colLeft, right = l.colRight - l.at.right;
        return left > body * 1.8 && (left - right).abs() < body * 2;
      });

  Object style(_Para p) => (
        (p.size / body * 10).round(),
        isBold(p),
        isCapitals(p),
        isCentered(p),
      );

  /// Different from the text around it.
  bool standsOut(int i) {
    final p = paras[i];
    return opens(i) ||
        p.heading ||
        isBold(p) ||
        (_room.contains(i) && (isCentered(p) || isCapitals(p)));
  }

  /// Short, and not a sentence of the story.
  bool titleLike(_Para p) =>
      p.lines.length <= 3 &&
      p.text.length <= 90 &&
      _isLetter(p.text) &&
      !RegExp(r'[.,;:—–-]$').hasMatch(p.text) &&
      !RegExp('^["“\'‘«©•]').hasMatch(p.text) &&
      !_contentsLine.hasMatch(p.text);

  /// Pages that were started before the last one was full.
  Set<int> openings(List<_Para> paras) {
    if (_opens.length < 3) return const {};
    final pages = paras.last.page - paras.first.page + 1;
    return pages / _opens.length < 3 ? const {} : {..._opens};
  }
}
