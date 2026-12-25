import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:isolate';

import 'package:deer_bookclub_app/models/goodreads_book.dart';

// ─────────────────────────────────────────────────────────────────────────
// Streaming CSV reader (RFC 4180): handles quotes, "" escapes, commas and
// line breaks inside quoted fields (Goodreads reviews have all of them).
// It is fed text in chunks, so the whole file is never held in memory.
// ─────────────────────────────────────────────────────────────────────────
class CsvRecordReader {
  final StringBuffer _field = StringBuffer();
  final List<String> _row = [];
  bool _inQuotes = false;
  bool _quoteSeen = false; // inside quotes, previous char was a quote

  void feed(String chunk, void Function(List<String> row) onRow) {
    for (var i = 0; i < chunk.length; i++) {
      final c = chunk.codeUnitAt(i);

      if (_inQuotes) {
        if (_quoteSeen) {
          if (c == 0x22) {
            _field.writeCharCode(0x22); // "" => literal quote
            _quoteSeen = false;
            continue;
          }
          _inQuotes = false; // that quote closed the field
          _quoteSeen = false;
          // fall through: handle c as unquoted
        } else {
          if (c == 0x22) {
            _quoteSeen = true;
          } else {
            _field.writeCharCode(c);
          }
          continue;
        }
      }

      if (c == 0x22 && _field.isEmpty) {
        _inQuotes = true;
      } else if (c == 0x2C) {
        _endField();
      } else if (c == 0x0A) {
        _endRow(onRow);
      } else if (c == 0x0D) {
        // ignore; the \n of \r\n ends the row
      } else {
        _field.writeCharCode(c);
      }
    }
  }

  /// Call after the last chunk. Throws FormatException if a quote never closed.
  void finish(void Function(List<String> row) onRow) {
    if (_inQuotes && !_quoteSeen) {
      throw const FormatException('Unterminated quoted field');
    }
    if (_field.isNotEmpty || _row.isNotEmpty) _endRow(onRow);
  }

  void _endField() {
    _row.add(_field.toString());
    _field.clear();
    _inQuotes = false;
    _quoteSeen = false;
  }

  void _endRow(void Function(List<String> row) onRow) {
    _endField();
    if (!(_row.length == 1 && _row[0].isEmpty)) onRow(List<String>.of(_row));
    _row.clear();
  }
}

class GoodreadsParseResult {
  final List<GoodreadsBook> books; // eligible + ambiguous (status == null)
  final int wantToRead; // excluded
  final int rows; // data rows seen
  final int duplicatesInFile;
  const GoodreadsParseResult(
      this.books, this.wantToRead, this.rows, this.duplicatesInFile);
}

class GoodreadsCsvParser {
  GoodreadsCsvParser._();

  static const requiredColumns = [
    'Book Id',
    'Title',
    'Author',
    'Exclusive Shelf',
  ];

  // Android's file picker often hands over files WITHOUT their ".csv" ending
  // (e.g. "goodreads_library_export"), so we only reject extensions that are
  // clearly something else, and otherwise look at what is inside the file.
  static const _notCsvExtensions = {
    'xlsx', 'xls', 'ods', 'numbers', 'pdf', 'zip', 'doc', 'docx',
    'png', 'jpg', 'jpeg', 'epub', 'json', 'xml', 'html', 'htm',
  };

  /// Fast checks (size, file type, header) before the real parse.
  static Future<void> validate(String path, int size) async {
    final name = path.split('/').last.split('\\').last;
    final ext = name.contains('.') ? name.split('.').last.toLowerCase() : '';
    const spreadsheetMsg =
        'Download the CSV directly from Goodreads rather than saving it as a spreadsheet.';
    if (_notCsvExtensions.contains(ext)) {
      throw const GoodreadsImportError(
          ImportErrorKind.unsupportedFormat, spreadsheetMsg);
    }
    if (size == 0) {
      throw const GoodreadsImportError(ImportErrorKind.empty,
          'Check that your Goodreads library has books, then export it again.');
    }
    final bytes = <int>[];
    await for (final chunk in File(path).openRead(0, 65536)) {
      bytes.addAll(chunk);
    }
    var head = utf8.decode(bytes, allowMalformed: true);
    if (head.startsWith('\uFEFF')) head = head.substring(1);
    if (head.startsWith('PK') || head.contains('\u0000')) {
      throw const GoodreadsImportError(
          ImportErrorKind.unsupportedFormat, spreadsheetMsg);
    }
    final firstLine = head.split('\n').first;
    if (!firstLine.contains(',')) {
      throw const GoodreadsImportError(ImportErrorKind.invalid,
          'The file couldn\'t be read as CSV. Download a fresh copy and upload it without editing it.');
    }
    final cols = firstLine.split(',').map((c) => c.trim().replaceAll('"', '')).toSet();
    if (!requiredColumns.every(cols.contains)) {
      throw const GoodreadsImportError(ImportErrorKind.unsupportedStructure,
          'This doesn\'t look like a Goodreads library export. Use Export Library on the Goodreads website.');
    }
  }

  /// Parses in a background isolate and reports REAL progress (bytes read).
  static Future<GoodreadsParseResult> parse(
    String path, {
    void Function(double fraction, int rows)? onProgress,
  }) async {
    final port = ReceivePort();
    final done = Completer<GoodreadsParseResult>();

    port.listen((dynamic msg) {
      if (done.isCompleted) return;
      if (msg is List) {
        // isolate crashed: [error, stackTrace]
        done.completeError(const GoodreadsImportError(
            ImportErrorKind.parsing, 'Something went wrong while reading the file.'));
        return;
      }
      final m = msg as Map;
      switch (m['type']) {
        case 'progress':
          onProgress?.call((m['fraction'] as num).toDouble(), m['rows'] as int);
        case 'result':
          final books = (m['books'] as List)
              .map((e) => GoodreadsBook.fromJson(Map<String, dynamic>.from(e as Map)))
              .toList();
          done.complete(GoodreadsParseResult(
              books, m['wantToRead'] as int, m['rows'] as int, m['duplicatesInFile'] as int));
        case 'error':
          done.completeError(GoodreadsImportError(
              ImportErrorKind.values.byName(m['kind'] as String), m['message'] as String));
      }
    });

    final isolate =
        await Isolate.spawn(_parseEntry, [port.sendPort, path], onError: port.sendPort);
    try {
      return await done.future;
    } finally {
      port.close();
      isolate.kill(priority: Isolate.immediate);
    }
  }
}

// ─────────────────────────────────────────────────────────────────────────
// Everything below runs INSIDE the isolate
// ─────────────────────────────────────────────────────────────────────────

class _Fail implements Exception {
  final String kind;
  final String message;
  _Fail(this.kind, this.message);
}

Future<void> _parseEntry(List<Object> args) async {
  final send = args[0] as SendPort;
  final path = args[1] as String;

  try {
    final file = File(path);
    final total = await file.length();
    var bytesRead = 0;
    var first = true;
    final reader = CsvRecordReader();
    final classifier = _Classifier();

    void onRow(List<String> row) {
      classifier.add(row);
      if (classifier.rows % 200 == 0) {
        send.send({
          'type': 'progress',
          'fraction': total == 0 ? 0.0 : (bytesRead / total).clamp(0.0, 1.0),
          'rows': classifier.rows,
        });
      }
    }

    final stream = file
        .openRead()
        .map((c) {
          bytesRead += c.length;
          return c;
        })
        .transform(const Utf8Decoder(allowMalformed: true));

    await for (var chunk in stream) {
      if (first) {
        first = false;
        if (chunk.startsWith('\uFEFF')) chunk = chunk.substring(1);
        if (chunk.contains('\u0000')) throw _Fail('invalid', 'Binary file');
      }
      reader.feed(chunk, onRow);
    }
    reader.finish(onRow);

    send.send({'type': 'progress', 'fraction': 1.0, 'rows': classifier.rows});
    final r = classifier.result();
    send.send({
      'type': 'result',
      'books': r.books.map((b) => b.toJson()).toList(),
      'wantToRead': r.wantToRead,
      'rows': r.rows,
      'duplicatesInFile': r.duplicatesInFile,
    });
  } on _Fail catch (e) {
    send.send({'type': 'error', 'kind': e.kind, 'message': e.message});
  } on FormatException {
    send.send({
      'type': 'error',
      'kind': 'invalid',
      'message':
          'The file couldn\'t be read as CSV. Download a fresh copy and upload it without editing it.'
    });
  } catch (_) {
    send.send({
      'type': 'error',
      'kind': 'parsing',
      'message': 'Something went wrong while reading the file.'
    });
  }
}

class _Classifier {
  Map<String, int>? _header;
  int rows = 0; // data rows
  int _wantToRead = 0;
  int _dupes = 0;
  final _seen = <String>{};
  final _books = <GoodreadsBook>[];

  // Names people give their DNF shelf. Matched on the EXCLUSIVE shelf.
  static const _dnfAliases = {'did-not-finish', 'dnf', 'abandoned'};

  static String _slug(String s) => s
      .toLowerCase()
      .trim()
      .replaceAll(RegExp(r'[^a-z0-9]+'), '-')
      .replaceAll(RegExp(r'^-+|-+$'), '');

  static final _seriesRe =
      RegExp(r'^(.*?)\s*\(([^()]+?),?\s*#\s*([0-9.\-]+)\)\s*$');
  static final _dateRe = RegExp(r'^(\d{4})/(\d{2})/(\d{2})$');

  String _col(List<String> r, String name) {
    final i = _header![name];
    if (i == null || i >= r.length) return '';
    return r[i].trim();
  }

  void add(List<String> row) {
    if (_header == null) {
      _header = {for (var i = 0; i < row.length; i++) row[i].trim(): i};
      for (final c in GoodreadsCsvParser.requiredColumns) {
        if (!_header!.containsKey(c)) {
          throw _Fail('unsupportedStructure',
              'This doesn\'t look like a Goodreads library export.');
        }
      }
      return;
    }
    rows++;

    final id = _col(row, 'Book Id');
    if (id.isEmpty) return; // a row with no id can't be tracked
    if (!_seen.add(id)) {
      _dupes++;
      return;
    }

    final rawShelf = _col(row, 'Exclusive Shelf');
    final shelf = _slug(rawShelf);
    final tags = _col(row, 'Bookshelves')
        .split(',')
        .map((t) => _slug(t.replaceAll(RegExp(r'\(#\d+\)'), '')))
        .where((t) => t.isNotEmpty)
        .toSet();
    final hasDnfTag = tags.any(_dnfAliases.contains);
    final readCount = int.tryParse(_col(row, 'Read Count')) ?? 0;
    final ratingRaw = double.tryParse(_col(row, 'My Rating')) ?? 0;

    ImportStatus? status;
    String? reason;

    if (shelf == 'read') {
      if (hasDnfTag) {
        reason = 'Marked Read, but also on a Did Not Finish shelf.';
      } else {
        status = ImportStatus.read;
      }
    } else if (shelf == 'currently-reading') {
      if (hasDnfTag) {
        reason = 'Marked Currently Reading, but also on a Did Not Finish shelf.';
      } else {
        status = ImportStatus.reading;
      }
    } else if (_dnfAliases.contains(shelf)) {
      status = ImportStatus.dnf;
    } else if (shelf == 'to-read') {
      if (readCount > 0 || ratingRaw > 0 || hasDnfTag) {
        reason = 'On Want to Read, but it has a rating, read count or DNF shelf.';
      } else {
        _wantToRead++;
        return; // excluded
      }
    } else {
      reason = 'Unrecognized shelf "$rawShelf".';
    }

    _books.add(_buildBook(row, id, status, reason, readCount, ratingRaw));
  }

  GoodreadsBook _buildBook(List<String> r, String id, ImportStatus? status,
      String? reason, int readCount, double ratingRaw) {
    var title = _col(r, 'Title');
    String? series;
    String? seriesNumber;
    final m = _seriesRe.firstMatch(title);
    if (m != null) {
      title = m.group(1)!.trim();
      series = m.group(2)!.trim();
      seriesNumber = m.group(3)!.trim();
    }

    String? isbn(String name) {
      final v = _col(r, name).replaceAll('=', '').replaceAll('"', '').trim();
      return v.isEmpty ? null : v;
    }

    String? date(String name) {
      final mm = _dateRe.firstMatch(_col(r, name));
      return mm == null ? null : '${mm.group(1)}-${mm.group(2)}-${mm.group(3)}';
    }

    final pages = int.tryParse(_col(r, 'Number of Pages'));
    final extra = _col(r, 'Additional Authors')
        .split(',')
        .map((a) => a.replaceAll(RegExp(r'\s+'), ' ').trim())
        .where((a) => a.isNotEmpty)
        .toList();

    return GoodreadsBook(
      sourceId: id,
      title: title,
      author: _col(r, 'Author').replaceAll(RegExp(r'\s+'), ' '),
      additionalAuthors: extra,
      series: series,
      seriesNumber: seriesNumber,
      isbn10: isbn('ISBN'),
      isbn13: isbn('ISBN13'),
      pages: (pages != null && pages > 0) ? pages : null,
      rating: ratingRaw > 0 ? ratingRaw : null, // 0 means "not rated"
      dateRead: date('Date Read'), // never fall back to Date Added
      dateAdded: date('Date Added'),
      readCount: readCount,
      status: status,
      reviewReason: reason,
    );
  }

  GoodreadsParseResult result() {
    if (_header == null || rows == 0) {
      throw _Fail('empty', 'There aren\'t any books in the selected file.');
    }
    return GoodreadsParseResult(_books, _wantToRead, rows, _dupes);
  }
}