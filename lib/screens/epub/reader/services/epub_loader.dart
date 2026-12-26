import 'dart:io';
import 'dart:typed_data';

import 'package:path_provider/path_provider.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'package:deer_bookclub_app/models/book.dart';

class EpubLoader {
  static const String _bucket = 'bookclub-epubs';

  /// 1) local file  2) otherwise look up epub_path in bookclub_books
  /// and download it from the bookclub-epubs bucket, saving it locally.
  static Future<Uint8List> load(Book book) async {
    // personal library book: it has a file path and no database id
    if (book.id == null && book.path.isNotEmpty) {
      return File(book.path).readAsBytes();
    }
    final dir = await getApplicationDocumentsDirectory();
    // a saved copy always wins
    final saved = File('${dir.path}/deerbooks/${book.id}/book.epub');
    if (await saved.exists() && await saved.length() > 0) {
      return saved.readAsBytes();
    }
    final file = File('${dir.path}/deerbooks/${book.id}.epub');

    // 1) already on this device
    if (await file.exists() && await file.length() > 0) {
      return file.readAsBytes();
    }

    // 2) ask the table where the epub lives
    final row = await Supabase.instance.client
        .from('bookclub_books')
        .select('epub_path')
        .eq('id', book.id!)
        .maybeSingle();

    final String? epubPath = row?['epub_path'] as String?;
    if (epubPath == null || epubPath.isEmpty) {
      throw Exception('No epub_path found for book ${book.id}');
    }

    // 3) download from the bucket
    final Uint8List bytes = await Supabase.instance.client.storage
        .from(_bucket)
        .download(epubPath);

    // an epub is a zip file, so it must start with "PK"
    if (bytes.length < 4 || bytes[0] != 0x50 || bytes[1] != 0x4B) {
      throw Exception('Downloaded file is not a valid epub.');
    }

    // 4) save it locally for next time
    await file.parent.create(recursive: true);
    await file.writeAsBytes(bytes);

    return bytes;
  }
}