import 'dart:async';
import 'dart:io';
import 'dart:isolate';

import 'package:flutter/foundation.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

import 'package:deer_bookclub_app/screens/epub/reader/copies/epub_check.dart';

import 'epub_writer.dart';
import 'pdf_layout.dart';
import 'pdf_reader.dart';

/// Turns a PDF into an EPUB on the phone, so the reader, the comments and the
/// check for the same book work as with any other EPUB. Only text comes along.
class PdfToEpub {
  static bool isPdf(String path) {
    if (p.extension(path).toLowerCase() == '.pdf') return true;
    try {
      final file = File(path).openSync();
      try {
        return String.fromCharCodes(file.readSync(5)) == '%PDF-';
      } finally {
        file.closeSync();
      }
    } catch (_) {
      return false;
    }
  }

  final _progress = ValueNotifier<double>(0);
  SendPort? _stop;
  bool _cancelled = false;

  /// From 0 to 1.
  ValueListenable<double> get progress => _progress;

  void cancel() {
    _cancelled = true;
    _stop?.send(null);
  }

  /// The path of the new EPUB, in a temporary folder and named after the PDF.
  /// Null when it was cancelled. Throws an EpubProblem that says what is wrong.
  Future<String?> convert(String pdfPath) async {
    final dir = Directory(
        p.join((await getTemporaryDirectory()).path, 'from_pdf'));
    await _clear(dir);
    await dir.create(recursive: true);
    final target =
        p.join(dir.path, '${p.basenameWithoutExtension(pdfPath)}.epub');

    final port = ReceivePort();
    try {
      await Isolate.spawn(_work, (port.sendPort, pdfPath, target),
          onError: port.sendPort, onExit: port.sendPort);
      await for (final message in port) {
        switch (message) {
          case SendPort stop:
            _stop = stop;
            if (_cancelled) stop.send(null);
          case double done:
            if (!_cancelled) _progress.value = done;
          case (:final String? path, :final String? problem):
            if (problem != null) throw EpubProblem(problem);
            return _cancelled ? null : path;
          default: // it crashed, or ended without an answer
            debugPrint('PDF ERROR: $message');
            throw const EpubProblem('Couldn\'t turn that PDF into an EPUB.');
        }
      }
      return null;
    } finally {
      port.close();
    }
  }

  void dispose() => _progress.dispose();

  /// Books from earlier have been copied to where they belong by now.
  static Future<void> _clear(Directory dir) async {
    try {
      if (!await dir.exists()) return;
      final old = DateTime.now().subtract(const Duration(hours: 1));
      await for (final f in dir.list()) {
        if ((await f.stat()).modified.isBefore(old)) {
          await f.delete(recursive: true);
        }
      }
    } catch (e) {
      debugPrint('CLEAR CONVERTED ERROR: $e');
    }
  }

  static Future<void> _work((SendPort, String, String) job) async {
    final (out, pdfPath, target) = job;
    final stop = ReceivePort();
    var stopped = false;
    stop.listen((_) => stopped = true);
    out.send(stop.sendPort);
    void answer({String? path, String? problem}) =>
        out.send((path: path, problem: problem));
    PdfReader? pdf;
    try {
      pdf = PdfReader.open(pdfPath);
      final pages = <PdfPageLines>[];
      for (var i = 0; i < pdf.pageCount; i++) {
        pages.add(pdf.page(i));
        if (i % 8 != 0) continue;
        out.send(0.9 * (i + 1) / pdf.pageCount);
        await Future<void>.delayed(Duration.zero); // hear a cancel
        if (stopped) return answer();
      }
      if (_unreadable(pages) case final problem?) {
        return answer(problem: problem);
      }
      final title = _title(pdf.info('Title'), pdfPath);
      final chapters =
          layOutBook(pages, pdf.outline(), fallbackTitle: title);
      if (chapters.isEmpty) return answer(problem: _scanned);
      out.send(0.95);
      final author = cleanText(pdf.info('Author'));
      await File(target).writeAsBytes(
          writeEpub(
            chapters,
            title: title,
            author: author.isEmpty ? 'Unknown Author' : author,
            language: isRightToLeft(pages) ? 'ar' : 'en',
            cover: pdf.cover(),
          ),
          flush: true);
      out.send(1.0);
      answer(path: target);
    } on PdfFaultException catch (e) {
      answer(problem: e.fault == PdfFault.password ? _locked : _damaged);
    } finally {
      pdf?.close();
      stop.close();
    }
  }

  static const _damaged = 'That PDF can\'t be opened. It may be damaged.';
  static const _locked =
      'This PDF is locked with a password, so it can\'t be turned into an '
      'EPUB. You need a copy without a password.';
  static const _scanned =
      'This PDF is made of pictures of pages, like a scan, so there is no text '
      'to turn into an EPUB. Look for a PDF whose words you can select, or an '
      'EPUB.';
  static const _garbled =
      'The letters in this PDF are stored in a way that can\'t be read as '
      'text. Look for another PDF of the book, or an EPUB.';

  /// What is wrong with the text, if anything.
  static String? _unreadable(List<PdfPageLines> pages) {
    var letters = 0, unknown = 0, withText = 0;
    for (final page in pages) {
      var here = 0;
      for (final l in page.lines) {
        for (final c in l.text.runes) {
          if (c == 32) continue;
          here++;
          if (isUnknownLetter(c)) unknown++;
        }
      }
      if (here >= 50) withText++;
      letters += here;
    }
    // some scans have a page or two of real text, added by a website
    if (letters < 50 || withText < pages.length * 0.2) return _scanned;
    if (unknown > letters * 0.1) return _garbled;
    return null;
  }

  /// Many programs fill in the name of a file or of themselves as the title.
  static String _title(String given, String path) {
    final title = cleanText(given);
    final useless = RegExp(
        r'^(untitled|title|unknown|document|microsoft word\b.*|powerpoint\b.*|'
        r'layout \d+|.*\.(docx?|pdf|indd|qxp|qxd|rtf|tex|dvi|odt|html?))$|'
        r'^[\W\d_]*$',
        caseSensitive: false,
        unicode: true);
    if (title.isNotEmpty &&
        (RegExp(r'\p{L}', unicode: true).hasMatch(title)) &&
        !useless.hasMatch(title)) {
      return title;
    }
    final name = p
        .basenameWithoutExtension(path)
        .replaceAll(RegExp(r'[_+]+'), ' ')
        .trim();
    return name.isEmpty ? 'Unknown Title' : name;
  }
}
