// import 'package:flutter/material.dart';

// import '../models/reader_models.dart';
// import '../models/reader_settings.dart';
// import 'book_fonts.dart';

// /// Turns text + style runs into a TextSpan. Used by BOTH the paginator and
// /// the page, so what is measured is exactly what is drawn.
// class SpanBuilder {
//   static SpanBuilder? _last;

//   static SpanBuilder of(ReaderSettings s) {
//     final l = _last;
//     if (l != null && identical(l.settings, s)) return l;
//     return _last = SpanBuilder._(s);
//   }

//   final ReaderSettings settings;
//   SpanBuilder._(this.settings);

//   final Map<RunStyle, TextStyle> _cache = {};

//   late final TextStyle headingStyle =
//       settings.styleFor(size: settings.fontSize + 5, height: 1.3);

//   TextStyle styleOf(RunStyle rs) => _cache.putIfAbsent(rs, () => _make(rs));

//   TextStyle _make(RunStyle rs) {
//     final fam = rs.family;
//     String? embedded;
//     String? google;
//     if (fam != null) {
//       embedded = BookFonts.resolve(fam, bold: rs.bold, italic: rs.italic);
//       if (embedded == null) google = BookFonts.googleFallback(fam);
//     }
//     debugPrint('RUN FAMILY: $fam -> embedded: $embedded, google: $google');

//     double size = settings.fontSize;
//     if (rs.smallCaps) size *= 0.82;
//     if (google == 'Courier Prime') size *= 0.95;

//     TextStyle st;
//     if (embedded != null) {
//       st = TextStyle(
//         fontFamily: embedded,
//         fontSize: size,
//         height: settings.lineHeight,
//         color: settings.palette.text,
//         fontWeight: rs.bold ? FontWeight.w700 : FontWeight.w400,
//         fontStyle: rs.italic ? FontStyle.italic : FontStyle.normal,
//       );
//     } else {
//       st = settings.styleFor(
//         googleFamily: google,
//         size: size,
//         bold: rs.bold,
//         italic: rs.italic,
//       );
//     }

//     if (rs.underline) {
//       st = st.copyWith(
//         decoration: TextDecoration.underline,
//         decorationColor: settings.palette.text,
//       );
//     }
//     return st;
//   }

//   /// Requests every style the book uses, so fonts can load before measuring.
//   void warm(List<ReaderChapter> chapters) {
//     styleOf(RunStyle.plain);
//     headingStyle;
//     for (final c in chapters) {
//       for (final b in c.blocks) {
//         for (final r in b.runs) {
//           styleOf(r.style);
//         }
//       }
//     }
//   }

//   /// [wsFrom] / [ws]: extra word spacing from that character on (used to
//   /// justify the last line of a paragraph that continues on the next page).
//   TextSpan build(
//     String text,
//     List<StyleRun> runs, {
//     bool heading = false,
//     int wsFrom = -1,
//     double ws = 0,
//   }) {
//     if (heading) return TextSpan(text: text, style: headingStyle);

//     final list = runs.isEmpty
//         ? <StyleRun>[StyleRun(0, text.length, RunStyle.plain)]
//         : runs;
//     final children = <InlineSpan>[];

//     void add(int a, int b, RunStyle rs) {
//       if (b <= a) return;
//       var t = text.substring(a, b);
//       if (rs.smallCaps) {
//         final u = t.toUpperCase();
//         if (u.length == t.length) t = u;
//       }
//       var st = styleOf(rs);
//       if (wsFrom >= 0 && ws > 0 && a >= wsFrom) {
//         st = st.copyWith(wordSpacing: ws);
//       }
//       children.add(TextSpan(text: t, style: st));
//     }

//     for (final r in list) {
//       if (wsFrom > r.start && wsFrom < r.end) {
//         add(r.start, wsFrom, r.style);
//         add(wsFrom, r.end, r.style);
//       } else {
//         add(r.start, r.end, r.style);
//       }
//     }
//     return TextSpan(children: children);
//   }
// }