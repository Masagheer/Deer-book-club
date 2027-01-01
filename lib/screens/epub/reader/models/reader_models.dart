enum FooterMode { pageOfTotal, leftInChapter, hidden }

// font changes
class ReaderBlock {
  final String text;
  final bool heading;
  final bool center;
  const ReaderBlock(this.text, {this.heading = false, this.center = false});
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
  const ReaderPageItem(this.text, this.heading, this.startChar,
      {this.center = false, this.continues = false});
}

class ReaderPage {
  final int chapterIndex;
  final List<ReaderPageItem> items;
  final double height; // of the text as measured, to know what is left under it
  ReaderPage(this.chapterIndex, this.items, {this.height = double.infinity});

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