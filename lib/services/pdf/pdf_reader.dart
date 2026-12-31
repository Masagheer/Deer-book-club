import 'dart:ffi';
import 'dart:typed_data';

import 'package:ffi/ffi.dart';
import 'package:image/image.dart' as img;
import 'package:pdfium_flutter/pdfium_flutter.dart';

import 'pdf_layout.dart';

enum PdfFault { damaged, password }

class PdfFaultException implements Exception {
  final PdfFault fault;
  const PdfFaultException(this.fault);
}

/// Reads one PDF with PDFium, the reader inside Chrome. Every call blocks, so
/// use it away from the UI, and close it.
class PdfReader {
  static PDFium? _lib;
  final PDFium _pdf;
  final FPDF_DOCUMENT _doc;
  PdfReader._(this._pdf, this._doc);

  static PdfReader open(String path) {
    final pdf = _lib ??= getPdfium()..FPDF_InitLibrary();
    final name = path.toNativeUtf8();
    try {
      final doc = pdf.FPDF_LoadDocument(name.cast(), nullptr);
      if (doc == nullptr) {
        // 4: needs a password, 5: a lock PDFium doesn't know
        final error = pdf.FPDF_GetLastError();
        throw PdfFaultException(error == 4 || error == 5
            ? PdfFault.password
            : PdfFault.damaged);
      }
      return PdfReader._(pdf, doc);
    } finally {
      malloc.free(name);
    }
  }

  void close() => _pdf.FPDF_CloseDocument(_doc);

  late final int pageCount = _pdf.FPDF_GetPageCount(_doc);

  /// 'Title' or 'Author', as whoever made the file filled it in.
  String info(String tag) {
    final name = tag.toNativeUtf8();
    try {
      return _utf16((buffer, size) =>
          _pdf.FPDF_GetMetaText(_doc, name.cast(), buffer, size));
    } finally {
      malloc.free(name);
    }
  }

  /// The lines of a page in reading order. A broken page is empty.
  PdfPageLines page(int index) {
    final page = _pdf.FPDF_LoadPage(_doc, index);
    if (page == nullptr) return const PdfPageLines([]);
    final text = _pdf.FPDFText_LoadPage(page);
    try {
      if (text == nullptr) return const PdfPageLines([]);
      return PdfPageLines(using((arena) => _lines(text, arena)));
    } finally {
      if (text != nullptr) _pdf.FPDFText_ClosePage(text);
      _pdf.FPDF_ClosePage(page);
    }
  }

  List<PdfLine> _lines(FPDF_TEXTPAGE text, Arena arena) {
    final [l, r, b, t, x, y] = [for (var i = 0; i < 6; i++) arena<Double>()];
    final box = arena<FS_RECTF>();
    final out = LineBuilder();
    final flags = arena<Int>();
    final name = arena<Uint8>(128);
    var newWord = true, bold = false;
    final count = _pdf.FPDFText_CountChars(text);
    for (var i = 0; i < count; i++) {
      final code = _pdf.FPDFText_GetUnicode(text, i);
      if (code == 10 || code == 13) {
        out.newLine();
        newWord = true;
        continue;
      }
      if (code == 32 || code == 9 || code == 0xA0) {
        out.space();
        newWord = true;
        continue;
      }
      if (code == 0) continue;
      _pdf.FPDFText_GetCharBox(text, i, l, r, b, t);
      _pdf.FPDFText_GetCharOrigin(text, i, x, y);
      // as tall as the font, whatever the letter
      final tall = _pdf.FPDFText_GetLooseCharBox(text, i, box) != 0
          ? (box.ref.top - box.ref.bottom).abs()
          : 0.0;
      if (newWord) {
        newWord = false;
        final size = _pdf.FPDFText_GetFontInfo(
            text, i, name.cast(), 128, flags.cast());
        bold = size > 1 &&
            size <= 128 &&
            _boldName.hasMatch(
                String.fromCharCodes(name.asTypedList(size - 1)));
      }
      out.add(code,
          bold: bold,
          left: l.value,
          right: r.value,
          base: y.value,
          size: tall > 0 ? tall : (t.value - b.value).abs() * 1.4);
    }
    return out.finish();
  }

  static final _boldName =
      RegExp('bold|black|heavy|[-,]bd', caseSensitive: false);

  /// The bookmarks of the file: usually its chapters.
  List<PdfOutlineItem> outline() {
    final out = <PdfOutlineItem>[];
    using((arena) {
      final [hasX, hasY, hasZoom] = [
        for (var i = 0; i < 3; i++) arena<FPDF_BOOL>()
      ];
      final [x, y, zoom] = [for (var i = 0; i < 3; i++) arena<FS_FLOAT>()];
      final seen = <int>{}; // broken files can go round in circles
      void walk(FPDF_BOOKMARK parent, int level) {
        var node = _pdf.FPDFBookmark_GetFirstChild(_doc, parent);
        while (node != nullptr && seen.length < 5000 && seen.add(node.address)) {
          var dest = _pdf.FPDFBookmark_GetDest(_doc, node);
          if (dest == nullptr) {
            final action = _pdf.FPDFBookmark_GetAction(node);
            if (action != nullptr) {
              dest = _pdf.FPDFAction_GetDest(_doc, action);
            }
          }
          final page =
              dest == nullptr ? -1 : _pdf.FPDFDest_GetDestPageIndex(_doc, dest);
          final title = cleanText(_utf16((buffer, size) =>
              _pdf.FPDFBookmark_GetTitle(node, buffer, size)));
          if (page >= 0 && title.isNotEmpty) {
            final found = _pdf.FPDFDest_GetLocationInPage(
                dest, hasX, hasY, hasZoom, x, y, zoom);
            out.add(PdfOutlineItem(title, page, level,
                y: found != 0 && hasY.value != 0 ? y.value : null));
          }
          if (level < 6) walk(node, level + 1);
          node = _pdf.FPDFBookmark_GetNextSibling(_doc, node);
        }
      }

      walk(nullptr, 0);
    });
    return out;
  }

  /// The first page as a picture, for the cover.
  Uint8List? cover({int width = 800}) {
    final page = _pdf.FPDF_LoadPage(_doc, 0);
    if (page == nullptr) return null;
    FPDF_BITMAP bitmap = nullptr;
    try {
      final w = _pdf.FPDF_GetPageWidthF(page);
      final h = _pdf.FPDF_GetPageHeightF(page);
      if (w <= 0 || h <= 0) return null;
      final height = (width * h / w).round().clamp(1, width * 3);
      bitmap = _pdf.FPDFBitmap_Create(width, height, 0);
      if (bitmap == nullptr) return null;
      _pdf.FPDFBitmap_FillRect(bitmap, 0, 0, width, height, 0xFFFFFFFF);
      _pdf.FPDF_RenderPageBitmap(bitmap, page, 0, 0, width, height, 0, 0);
      final pixels = _pdf.FPDFBitmap_GetBuffer(bitmap)
          .cast<Uint8>()
          .asTypedList(width * height * 4);
      return Uint8List.fromList(img.encodeJpg(
          img.Image.fromBytes(width, height, pixels, format: img.Format.bgra),
          quality: 82));
    } finally {
      if (bitmap != nullptr) _pdf.FPDFBitmap_Destroy(bitmap);
      _pdf.FPDF_ClosePage(page);
    }
  }

  /// PDFium first says how many bytes it needs, then fills them in.
  static String _utf16(int Function(Pointer<Void> buffer, int size) read) {
    final size = read(nullptr, 0);
    if (size <= 2) return '';
    final buffer = malloc<Uint8>(size);
    try {
      read(buffer.cast(), size);
      return String.fromCharCodes(
              buffer.cast<Uint16>().asTypedList(size ~/ 2 - 1))
          .trim();
    } finally {
      malloc.free(buffer);
    }
  }
}
