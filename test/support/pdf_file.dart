import 'dart:convert';
import 'dart:typed_data';

/// A line of text on a page: where it starts, from the bottom left.
typedef PdfText = (double x, double y, double size, String text);

/// A small but real PDF. Letters are in Helvetica, which every reader has.
Uint8List pdfFile(
  List<List<PdfText>> pages, {
  String? title,
  String? author,
  List<(String title, int page)> bookmarks = const [],
}) {
  String text(String s) =>
      s.replaceAllMapped(RegExp(r'[\\()]'), (m) => '\\${m[0]}');
  final objects = <String>[]; // numbered from 1
  int add(String body) => (objects..add(body)).length;

  add('<< /Type /Catalog /Pages 2 0 R'
      '${bookmarks.isEmpty ? '' : ' /Outlines 5 0 R'} >>');
  final firstPage = 6 + bookmarks.length;
  add('<< /Type /Pages /Count ${pages.length} /Kids ['
      '${[for (var i = 0; i < pages.length; i++) '${firstPage + i * 2} 0 R'].join(' ')}] >>');
  add('<< /Type /Font /Subtype /Type1 /BaseFont /Helvetica '
      '/Encoding /WinAnsiEncoding >>');
  add('<< ${title == null ? '' : '/Title (${text(title)})'} '
      '${author == null ? '' : '/Author (${text(author)})'} >>');
  add(bookmarks.isEmpty
      ? '<< >>'
      : '<< /First 6 0 R /Last ${5 + bookmarks.length} 0 R '
          '/Count ${bookmarks.length} >>');
  for (final (i, (name, page)) in bookmarks.indexed) {
    add('<< /Title (${text(name)}) /Parent 5 0 R '
        '${i == 0 ? '' : '/Prev ${5 + i} 0 R '}'
        '${i == bookmarks.length - 1 ? '' : '/Next ${7 + i} 0 R '}'
        '/Dest [${firstPage + page * 2} 0 R /Fit] >>');
  }
  for (final lines in pages) {
    final draw = [
      for (final (x, y, size, s) in lines)
        'BT /F $size Tf $x $y Td (${text(s)}) Tj ET',
    ].join('\n');
    add('<< /Type /Page /Parent 2 0 R /MediaBox [0 0 400 600] '
        '/Resources << /Font << /F 3 0 R >> >> '
        '/Contents ${objects.length + 2} 0 R >>');
    add('<< /Length ${draw.length} >>\nstream\n$draw\nendstream');
  }

  final out = StringBuffer('%PDF-1.4\n');
  final at = <int>[];
  for (final (i, o) in objects.indexed) {
    at.add(out.length);
    out.write('${i + 1} 0 obj\n$o\nendobj\n');
  }
  final table = out.length;
  out.write('xref\n0 ${at.length + 1}\n0000000000 65535 f \n');
  for (final a in at) {
    out.write('${'$a'.padLeft(10, '0')} 00000 n \n');
  }
  out.write('trailer\n<< /Size ${at.length + 1} /Root 1 0 R /Info 4 0 R >>\n'
      'startxref\n$table\n%%EOF');
  return latin1.encode(out.toString());
}

/// Sets [chapters] like a printed book: a title on every page and a number
/// below it, paragraphs that start further in and go on over the page.
List<List<PdfText>> printedBook(List<List<String>> chapters,
    {bool titles = true}) {
  const perLine = 52, perPage = 30;
  final pages = <List<PdfText>>[];
  late double y;
  void newPage() {
    pages.add([
      if (pages.isNotEmpty) (150, 570, 8, 'THE QUIET DEER'),
      (195, 20, 8, '${pages.length + 1}'),
    ]);
    y = 540;
  }

  for (final (n, chapter) in chapters.indexed) {
    newPage();
    if (titles) {
      pages.last.add((150, 500, 18, 'Chapter ${n + 1}'));
      y = 450;
    }
    for (final paragraph in chapter) {
      var line = '';
      var first = true;
      void put() {
        if (y < 540 - perPage * 16) newPage();
        // a fixed width for every letter would need another font, so lines
        // are filled by the words' usual width instead
        pages.last.add((first ? 55 : 40, y, 11, line));
        y -= 16;
        first = false;
        line = '';
      }

      for (final word in paragraph.split(' ')) {
        final room = first ? perLine - 3 : perLine;
        if (line.isNotEmpty && line.length + 1 + word.length > room) put();
        line = line.isEmpty ? word : '$line $word';
      }
      put();
    }
  }
  return pages;
}
