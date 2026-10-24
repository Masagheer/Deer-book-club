import 'dart:io';
import 'dart:typed_data';

import 'package:epub_view/epub_view.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:path_provider/path_provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:http/http.dart' as http;

import 'package:deer_bookclub_app/models/book.dart';

class EpubReaderPage extends StatefulWidget {
  final Book book;

  const EpubReaderPage({super.key, required this.book});

  @override
  State<EpubReaderPage> createState() => _EpubReaderPageState();
}

class _EpubReaderPageState extends State<EpubReaderPage> {
  static const String _bucket = 'bookclub-epubs';

  EpubController? _controller;
  String? _error;
  int _chapterCount = 0;

  String get _cfiKey => 'epub_cfi_${widget.book.id}';

  @override
  void initState() {
    super.initState();
    _openBook();
  }

  // ----------------------------------------------------------------
  // LOADING
  // ----------------------------------------------------------------

  Future<void> _openBook() async {
    try {
      final Uint8List bytes = await _getEpubBytes();

      final prefs = await SharedPreferences.getInstance();
      final String? savedCfi = prefs.getString(_cfiKey);

      if (!mounted) return;

      setState(() {
        _controller = EpubController(
          document: EpubDocument.openData(bytes),
          epubCfi: savedCfi,
        );
      });
    } catch (e, stack) {
      debugPrint('EPUB LOAD ERROR: $e');
      debugPrint('$stack');
      if (!mounted) return;
      setState(() {
        _error = 'Could not open this book.\n\n$e';
      });
    }
  }

  /// 1) local file  2) otherwise look up epub_path in bookclub_books
  /// and download it from the bookclub-epubs bucket, saving it locally.
  Future<Uint8List> _getEpubBytes() async {
    final dir = await getApplicationDocumentsDirectory();
    final fileName = '${widget.book.id}.epub';
    final newPath = '${dir.path}/deerbooks/$fileName';
    final file = File(newPath);

    // 1) already on this device
    if (await file.exists() && await file.length() > 0) {
      return file.readAsBytes();
    }

    // 2) ask the table where the epub lives
    final row = await Supabase.instance.client
        .from('bookclub_books')
        .select('epub_path')
        .eq('id', widget.book.id!)
        .maybeSingle();

    final String? epubPath = row?['epub_path'] as String?;
    if (epubPath == null || epubPath.isEmpty) {
      throw Exception('No epub_path found for book ${widget.book.id}');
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

  Future<Uint8List> _downloadEpub() async {
    final String raw = widget.book.epubPath ?? '';

    // 1) If it's a full public URL, just fetch it.
    if (raw.startsWith('http')) {
      try {
        final res = await http.get(Uri.parse(raw));
        if (res.statusCode == 200 && res.bodyBytes.isNotEmpty) {
          return res.bodyBytes;
        }
      } catch (e) {
        debugPrint('Direct EPUB download failed, trying storage API: $e');
      }
    }

    // 2) Otherwise (private bucket, or plain object path) use the
    //    Supabase storage API, which sends the logged-in user's session.
    final String? objectPath = _objectPath(raw);
    if (objectPath == null || objectPath.isEmpty) {
      throw Exception('Invalid epub path: $raw');
    }

    return Supabase.instance.client.storage.from(_bucket).download(objectPath);
  }

  /// Turns either a full URL or a plain path into the object path
  /// inside the bucket.
  String? _objectPath(String value) {
    if (!value.startsWith('http')) return value;

    const marker = '/$_bucket/';
    final index = value.indexOf(marker);
    if (index == -1) return null;

    return Uri.decodeComponent(
      value.substring(index + marker.length).split('?').first,
    );
  }

  // ----------------------------------------------------------------
  // PROGRESS
  // ----------------------------------------------------------------

  Future<void> _saveProgress() async {
    final cfi = _controller?.generateEpubCfi();
    if (cfi == null) return;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_cfiKey, cfi);
  }

  @override
  void dispose() {
    _saveProgress();
    _controller?.dispose();
    super.dispose();
  }

  // ----------------------------------------------------------------
  // UI
  // ----------------------------------------------------------------

  @override
  Widget build(BuildContext context) {
    final controller = _controller;

    return Scaffold(
      backgroundColor: const Color(0xFFFBF7F2),
      appBar: AppBar(
        backgroundColor: const Color(0xFFFBF7F2),
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        iconTheme: const IconThemeData(color: Colors.black),
        title: controller == null
            ? Text(
                widget.book.title,
                style: GoogleFonts.breeSerif(fontSize: 16, color: Colors.black),
              )
            : EpubViewActualChapter(
                controller: controller,
                builder: (chapterValue) {
                  final chapterTitle =
                      chapterValue?.chapter?.Title?.replaceAll('\n', '').trim();
                  final number = chapterValue?.chapterNumber;

                  return Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        widget.book.title,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: GoogleFonts.breeSerif(
                          fontSize: 15,
                          color: Colors.black,
                        ),
                      ),
                      Text(
                        [
                          if (chapterTitle != null && chapterTitle.isNotEmpty)
                            chapterTitle,
                          if (number != null && _chapterCount > 0)
                            '$number / $_chapterCount',
                        ].join('  •  '),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: GoogleFonts.figtree(
                          fontSize: 11,
                          color: const Color(0xFFA2A2A2),
                        ),
                      ),
                    ],
                  );
                },
              ),
      ),
      drawer: controller == null
          ? null
          : Drawer(
              child: SafeArea(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Padding(
                      padding: const EdgeInsets.all(20),
                      child: Text(
                        'Contents',
                        style: GoogleFonts.breeSerif(fontSize: 20),
                      ),
                    ),
                    Expanded(
                      child: EpubViewTableOfContents(controller: controller),
                    ),
                  ],
                ),
              ),
            ),
      body: _error != null
          ? Center(
              child: Padding(
                padding: const EdgeInsets.all(32),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      _error!,
                      textAlign: TextAlign.center,
                      style: GoogleFonts.figtree(fontSize: 14),
                    ),
                    const SizedBox(height: 16),
                    TextButton(
                      onPressed: () {
                        setState(() => _error = null);
                        _openBook();
                      },
                      child: const Text('Try again'),
                    ),
                  ],
                ),
              ),
            )
          : controller == null
              ? const Center(child: CircularProgressIndicator())
              : EpubView(
                  controller: controller,
                  onDocumentLoaded: (document) {
                    if (!mounted) return;
                    setState(() {
                      _chapterCount = document.Chapters?.length ?? 0;
                    });
                  },
                  onChapterChanged: (_) => _saveProgress(),
                  builders: EpubViewBuilders<DefaultBuilderOptions>(
                    options: DefaultBuilderOptions(
                      textStyle: GoogleFonts.breeSerif(
                        fontSize: 17,
                        height: 1.6,
                        color: Colors.black87,
                      ),
                      paragraphPadding: const EdgeInsets.symmetric(
                        horizontal: 22,
                        vertical: 4,
                      ),
                    ),
                    chapterDividerBuilder: (_) => const SizedBox.shrink(),
                    loaderBuilder: (_) =>
                        const Center(child: CircularProgressIndicator()),
                  ),
                ),
    );
  }
}