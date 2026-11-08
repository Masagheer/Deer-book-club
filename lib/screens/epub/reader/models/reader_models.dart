enum FooterMode { pageOfTotal, leftInChapter, hidden }

/// How a stretch of text is styled.
class RunStyle {
  final String? family; // CSS font-family, null = the reader's own font
  final bool bold;
  final bool italic;
  final bool underline;
  final bool smallCaps;

  const RunStyle({
    this.family,
    this.bold = false,
    this.italic = false,
    this.underline = false,
    this.smallCaps = false,
  });

  static const RunStyle plain = RunStyle();

  @override
  bool operator ==(Object o) =>
      o is RunStyle &&
      o.family == family &&
      o.bold == bold &&
      o.italic == italic &&
      o.underline == underline &&
      o.smallCaps == smallCaps;

  @override
  int get hashCode => Object.hash(family, bold, italic, underline, smallCaps);
}

class StyleRun {
  final int start;
  final int end;
  final RunStyle style;
  const StyleRun(this.start, this.end, this.style);
}

/// The runs of [runs] that fall inside [from, to), re-based to start at 0.
List<StyleRun> sliceRuns(List<StyleRun> runs, int from, int to) {
  final out = <StyleRun>[];
  for (final r in runs) {
    if (r.end <= from) continue;
    if (r.start >= to) break;
    final a = (r.start > from ? r.start : from) - from;
    final b = (r.end < to ? r.end : to) - from;
    if (b > a) out.add(StyleRun(a, b, r.style));
  }
  return out;
}

class ReaderBlock {
  final String text;
  final bool heading;
  final bool center;
  final List<StyleRun> runs;
  const ReaderBlock(
    this.text, {
    this.heading = false,
    this.center = false,
    this.runs = const [],
  });
}

class ReaderChapter {
  final String title;
  final List<ReaderBlock> blocks;
  ReaderChapter(this.title, this.blocks);
}

class ReaderPageItem {
  final String text;
  final bool heading;
  final bool center;
  final bool continues; // paragraph keeps going on the next page
  final int startChar; // position in the whole book
  final List<StyleRun> runs;
  const ReaderPageItem(
    this.text,
    this.heading,
    this.startChar, {
    this.center = false,
    this.continues = false,
    this.runs = const [],
  });
}

class ReaderPage {
  final int chapterIndex;
  final List<ReaderPageItem> items;
  ReaderPage(this.chapterIndex, this.items);

  int get startChar => items.first.startChar;
}

class TocNode {
  final String title;
  final String? file;
  final String? anchor;
  final List<TocNode> children;
  int? charOffset; // where this entry starts, measured in characters
  TocNode(this.title, this.file, this.anchor, this.children);
}

class ParsedBook {
  final List<ReaderChapter> chapters;
  final List<TocNode> toc;
  ParsedBook(this.chapters, this.toc);
}