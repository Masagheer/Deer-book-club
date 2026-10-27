import 'dart:async';
import 'dart:io';
import 'dart:math' as math;
import 'dart:typed_data';

import 'package:epubx/epubx.dart' show EpubReader, EpubChapter;
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:html/dom.dart' as dom;
import 'package:html/parser.dart' as html_parser;
import 'package:path_provider/path_provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'package:deer_bookclub_app/models/book.dart';

// ================================================================
// SMALL DATA CLASSES
// ================================================================

enum _FooterMode { pageOfTotal, leftInChapter, hidden }

class _Block {
  final String text;
  final bool heading;
  final bool center;
  const _Block(this.text, {this.heading = false, this.center = false});
}

class _Chapter {
  final String title;
  final List<_Block> blocks;
  _Chapter(this.title, this.blocks);
}

class _PageItem {
  final String text;
  final bool heading;
  final bool center;
  final bool continues; // paragraph keeps going on the next page
  final int startChar; // position in the whole book, used to save progress
  const _PageItem(this.text, this.heading, this.startChar,
      {this.center = false, this.continues = false});
}

class _PageData {
  final int chapterIndex;
  final List<_PageItem> items;
  _PageData(this.chapterIndex, this.items);

  int get startChar => items.first.startChar;
}

// ================================================================
// READER PAGE
// ================================================================

class EpubReaderPage extends StatefulWidget {
  final Book book;

  const EpubReaderPage({super.key, required this.book});

  @override
  State<EpubReaderPage> createState() => _EpubReaderPageState();
}

class _EpubReaderPageState extends State<EpubReaderPage> {
  static const String _bucket = 'bookclub-epubs';

  // ---- look & feel (tweak these) ----
  static const Color _pageColor = Color(0xFFFBF7F2);
  static const double _fontSize = 17;
  static const double _lineHeight = 1.55;
  static const double _hPad = 26;
  static const double _topPad = 12;
  static const double _footerHeight = 44;
  static const double _paraGap = 10;
  static const double _headingGap = 22;
  static const double _safety = 6; // spare room at the bottom of every page
  static const double _bodyLineHeight = _fontSize * _lineHeight;

  // ---- top bar ----
  static const double _barHeight = 56;
    static const double _bottomBarHeight = 64;
  static const Duration _barAnimation = Duration(milliseconds: 260);
  // how long the bar stays before hiding itself (change to minutes if you like)
  static const Duration _barAutoHide = Duration(seconds: 5);

  static const Set<String> _headingTags = {'h1', 'h2', 'h3', 'h4', 'h5', 'h6'};
  static const Set<String> _blockTags = {
    'p', 'div', 'section', 'article', 'blockquote', 'ul', 'ol', 'li',
    'table', 'tr', 'td', 'pre', 'aside', 'figure', 'body',
    'h1', 'h2', 'h3', 'h4', 'h5', 'h6',
  };

  final GlobalKey<ScaffoldState> _scaffoldKey = GlobalKey<ScaffoldState>();

  List<_Chapter> _chapters = [];
  List<_PageData> _pages = [];
  List<int> _chapterFirstPage = [];
  Set<String> _centeredClasses = {};

  PageController? _pageController;
  Size? _pagedSize;
  bool _parsed = false;
  bool _paginating = false;
  int _version = 0;
  int _currentPage = 0;
  int _anchorChar = 0; // where the reader is, measured in characters

  bool _barsVisible = true;
  _FooterMode _footerMode = _FooterMode.pageOfTotal;
  static const String _footerKey = 'epub_footer_mode';
  Timer? _hideTimer;

  String get _posKey => 'epub_pos_${widget.book.id}';

  TextStyle get _bodyStyle => GoogleFonts.breeSerif(
        fontSize: _fontSize,
        height: _lineHeight,
        color: Colors.black87,
      );

  TextStyle get _headingStyle => GoogleFonts.breeSerif(
        fontSize: _fontSize + 5,
        height: 1.3,
        color: Colors.black,
      );

  @override
  void initState() {
    super.initState();
    _openBook();
    _restartHideTimer();
  }

  @override
  void dispose() {
    _hideTimer?.cancel();
    _saveProgress();
    _pageController?.dispose();
    super.dispose();
  }

  // ----------------------------------------------------------------
  // TOP BAR SHOW / HIDE
  // ----------------------------------------------------------------

  void _restartHideTimer() {
    _hideTimer?.cancel();
    _hideTimer = Timer(_barAutoHide, () {
      if (mounted && _barsVisible) setState(() => _barsVisible = false);
    });
  }

  void _toggleBars() {
    if (_barsVisible) {
      _hideTimer?.cancel();
      setState(() => _barsVisible = false);
    } else {
      setState(() => _barsVisible = true);
      _restartHideTimer();
    }
  }

  // ----------------------------------------------------------------
  // LOADING
  // ----------------------------------------------------------------

  Future<void> _openBook() async {
    try {
      final Uint8List bytes = await _getEpubBytes();
      final chapters = await _parseChapters(bytes);

      if (chapters.isEmpty) {
        throw Exception('This book has no readable text.');
      }

      final prefs = await SharedPreferences.getInstance();
      _anchorChar = prefs.getInt(_posKey) ?? 0;

      final savedMode = (prefs.getInt(_footerKey) ?? 0).clamp(0, 2);
      _footerMode = _FooterMode.values[savedMode];

      if (!mounted) return;

      setState(() {
        _chapters = chapters;
        _parsed = true;
      });
    } catch (e, stack) {
      _fail(e, stack);
    }
  }

  void _fail(Object e, StackTrace stack) {
    debugPrint('EPUB LOAD ERROR: $e');
    debugPrint('$stack');
    if (!mounted) return;

    // grab the messenger before popping so it still works afterwards
    final messenger = ScaffoldMessenger.of(context);
    Navigator.pop(context);
    messenger.showSnackBar(
      const SnackBar(content: Text('Could not open this book')),
    );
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

  // ----------------------------------------------------------------
  // PARSING: epub -> chapters -> text blocks
  // ----------------------------------------------------------------

  Future<List<_Chapter>> _parseChapters(Uint8List bytes) async {
    final book = await EpubReader.readBook(bytes);

    // chapter titles from the table of contents, keyed by file name
    final titles = <String, String>{};
    void collect(List<EpubChapter>? list) {
      for (final ch in list ?? const <EpubChapter>[]) {
        final file = ch.ContentFileName;
        final title = ch.Title?.trim();
        if (file != null &&
            title != null &&
            title.isNotEmpty &&
            !titles.containsKey(file)) {
          titles[file] = title;
        }
        collect(ch.SubChapters);
      }
    }

    collect(book.Chapters);

    final htmlFiles = book.Content?.Html ?? {};

    // find CSS classes that the book centers
    final centered = <String>{};
    for (final css in (book.Content?.Css ?? {}).values) {
      final text = (css.Content ?? '')
          .replaceAll(RegExp(r'/\*.*?\*/', dotAll: true), '');
      for (final m in RegExp(r'([^{}]+)\{([^}]*)\}').allMatches(text)) {
        if (!RegExp(r'text-align\s*:\s*center', caseSensitive: false)
            .hasMatch(m.group(2)!)) {
          continue;
        }
        for (final sel in m.group(1)!.split(',')) {
          final one =
              RegExp(r'^\s*[a-zA-Z0-9]*\.([\w-]+)\s*$').firstMatch(sel);
          if (one != null) centered.add(one.group(1)!);
        }
      }
    }
    _centeredClasses = centered;

    final hrefById = <String, String>{};
    for (final item in book.Schema?.Package?.Manifest?.Items ?? []) {
      if (item.Id != null && item.Href != null) {
        hrefById[item.Id!] = item.Href!;
      }
    }

    // reading order comes from the spine
    final hrefs = <String>[];
    for (final ref in book.Schema?.Package?.Spine?.Items ?? []) {
      final href = hrefById[ref.IdRef];
      if (href != null) hrefs.add(href);
    }
    if (hrefs.isEmpty) hrefs.addAll(htmlFiles.keys);

    final chapters = <_Chapter>[];
    for (final href in hrefs) {
      final file = htmlFiles[href] ?? htmlFiles[Uri.decodeFull(href)];
      final content = file?.Content;
      if (content == null || content.isEmpty) continue;

      final body = html_parser.parse(content).body;
      if (body == null) continue;

      final blocks = <_Block>[];
      _collectBlocks(body, blocks);
      if (blocks.isEmpty) continue; // e.g. cover page with only an image

      var title = titles[href] ?? '';
      if (title.isEmpty && blocks.first.heading) title = blocks.first.text;

      chapters.add(_Chapter(title, blocks));
    }

    return chapters;
  }

  bool _isCentered(dom.Element el) {
    dom.Element? e = el;
    while (e != null) {
      final style = (e.attributes['style'] ?? '').toLowerCase();
      if (RegExp(r'text-align\s*:\s*center').hasMatch(style)) return true;
      if ((e.attributes['align'] ?? '').toLowerCase() == 'center') return true;
      if (e.localName == 'center') return true;
      final classes = (e.attributes['class'] ?? '').split(RegExp(r'\s+'));
      if (classes.any(_centeredClasses.contains)) return true;
      e = e.parent;
    }
    return false;
  }

  void _collectBlocks(dom.Element el, List<_Block> out) {
    final tag = el.localName ?? '';
    if (tag == 'script' || tag == 'style' || tag == 'head') return;

    if (_headingTags.contains(tag)) {
      final t = _clean(el.text);
      if (t.isNotEmpty) out.add(_Block(t, heading: true));
      return;
    }

    final hasBlockChild =
        el.children.any((c) => _blockTags.contains(c.localName));

    if (hasBlockChild) {
      for (final node in el.nodes) {
        if (node is dom.Element) {
          _collectBlocks(node, out);
        } else if (node is dom.Text) {
          final t = _clean(node.text);
          if (t.isNotEmpty) out.add(_Block(t, center: _isCentered(el)));
        }
      }
    } else {
      final t = _clean(el.text);
      if (t.isNotEmpty) out.add(_Block(t, center: _isCentered(el)));
    }
  }

  String _clean(String s) => s.replaceAll(RegExp(r'\s+'), ' ').trim();

  // ----------------------------------------------------------------
  // PAGINATION: measure text and fill pages
  // ----------------------------------------------------------------

  Future<void> _paginate(Size size) async {
    if (_paginating || !mounted || _pagedSize == size || _chapters.isEmpty) {
      return;
    }
    _paginating = true;

    try {
      final pages = await _buildPages(size);
      if (!mounted) return;

      // reopen at the page that contains the saved position
      var startPage = 0;
      for (int i = 0; i < pages.length; i++) {
        if (pages[i].startChar <= _anchorChar) {
          startPage = i;
        } else {
          break;
        }
      }

      final firstPage = List<int>.filled(_chapters.length, -1);
      for (int i = 0; i < pages.length; i++) {
        final c = pages[i].chapterIndex;
        if (firstPage[c] == -1) firstPage[c] = i;
      }

      final oldController = _pageController;

      setState(() {
        _pages = pages;
        _chapterFirstPage = firstPage;
        _pagedSize = size;
        _currentPage = startPage;
        _pageController = PageController(initialPage: startPage);
        _version++;
      });

      WidgetsBinding.instance
          .addPostFrameCallback((_) => oldController?.dispose());
    } catch (e, stack) {
      _fail(e, stack);
    } finally {
      _paginating = false;
    }
  }

  Future<List<_PageData>> _buildPages(Size size) async {
    final double textWidth = size.width - _hPad * 2;
    final double textHeight =
        math.max(120.0, size.height - _topPad - _footerHeight - _safety);

    final body = _bodyStyle;
    final heading = _headingStyle;

    // make sure the real font is loaded before measuring anything
    try {
      await GoogleFonts.pendingFonts();
    } catch (_) {}

    final pages = <_PageData>[];
    int globalChar = 0;
    int ticks = 0;

    for (int c = 0; c < _chapters.length; c++) {
      List<_PageItem> items = [];
      double used = 0;

      void flush() {
        if (items.isEmpty) return;
        pages.add(_PageData(c, items));
        items = [];
        used = 0;
      }

      for (final block in _chapters[c].blocks) {
        final style = block.heading ? heading : body;
        final double gap = block.heading ? _headingGap : _paraGap;
        final int blockStart = globalChar;
        int consumed = 0;
        String remaining = block.text;

        while (remaining.isNotEmpty) {
          // let the UI breathe while a big book is being measured
          if (++ticks % 60 == 0) {
            await Future<void>.delayed(Duration.zero);
          }

          final painter = TextPainter(
            text: TextSpan(text: remaining, style: style),
            textDirection: TextDirection.ltr,
            textAlign: (block.heading || block.center)
                ? TextAlign.center
                : TextAlign.left,
          )..layout(maxWidth: textWidth);

          final double h = painter.height;
          final double available = textHeight - used;

          // keep a heading together with a few lines of text
          if (block.heading &&
              items.isNotEmpty &&
              h + _bodyLineHeight * 3 > available) {
            painter.dispose();
            flush();
            continue;
          }

          // whole block fits on this page
          if (h <= available - 1) {
            items.add(
              _PageItem(remaining, block.heading, blockStart + consumed,
                  center: block.center),
            );
            used += h + gap;
            painter.dispose();
            break;
          }

          // block doesn't fit: work out how many lines do
          final lines = painter.computeLineMetrics();
          if (lines.isEmpty) {
            items.add(
              _PageItem(remaining, block.heading, blockStart + consumed,
                  center: block.center),
            );
            painter.dispose();
            break;
          }

          int fit = 0;
          double acc = 0;
          for (final line in lines) {
            if (acc + line.height <= available - 1) {
              acc += line.height;
              fit++;
            } else {
              break;
            }
          }

          // not enough room (or a lonely single line): start a new page
          final tooLittleRoom = fit == 0 || fit == 1;
          if (tooLittleRoom && items.isNotEmpty) {
            painter.dispose();
            flush();
            continue;
          }
          if (fit == 0) {
            fit = 1;
            acc = lines.first.height;
          }

          // find the character where the last fitting line ends
          final lastLineHeight = lines[fit - 1].height;
          final pos = painter.getPositionForOffset(
            Offset(textWidth / 2, acc - lastLineHeight / 2),
          );
          int end = painter.getLineBoundary(pos).end;
          painter.dispose();

          if (end <= 0 || end >= remaining.length) end = remaining.length;

          final chunk = remaining.substring(0, end).trimRight();
          items.add(_PageItem(chunk, block.heading, blockStart + consumed,
              center: block.center,
              continues: !block.heading && !block.center));
          flush();

          final rest = remaining.substring(end);
          final trimmed = rest.trimLeft();
          consumed += end + (rest.length - trimmed.length);
          remaining = trimmed;
        }

        globalChar += block.text.length + 1;
      }

      flush(); // every chapter starts on a fresh page
    }

    return pages;
  }

  // ----------------------------------------------------------------
  // PROGRESS + NAVIGATION
  // ----------------------------------------------------------------

  Future<void> _saveProgress() async {
    if (_pages.isEmpty) return;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt(_posKey, _anchorChar);
  }

  void _onPageChanged(int index) {
    setState(() => _currentPage = index);
    _anchorChar = _pages[index].startChar;
    _saveProgress();
  }

  void _flip(int delta) {
    final controller = _pageController;
    if (controller == null || !controller.hasClients) return;

    final target =
        math.max(0, math.min(_pages.length - 1, _currentPage + delta));
    if (target == _currentPage) return;

    controller.animateToPage(
      target,
      duration: const Duration(milliseconds: 260),
      curve: Curves.easeOutCubic,
    );
  }

  // ----------------------------------------------------------------
  // UI
  // ----------------------------------------------------------------

    @override
    Widget build(BuildContext context) {
      // keep the bars up while the book is still loading
      final bool showBar = _barsVisible || _pages.isEmpty;

      return Scaffold(
        key: _scaffoldKey,
        backgroundColor: _pageColor,
        endDrawer: _pages.isEmpty ? null : _buildContentsDrawer(),
        endDrawerEnableOpenDragGesture: false, // so it never fights page swipes
        body: Stack(
          children: [
            // the page: text only
            Positioned.fill(
              child: SafeArea(
                child: !_parsed ? _buildLoader('Opening book…') : _buildReader(),
              ),
            ),

            // top bar: slides down from the top
            Positioned(
              top: 0,
              left: 0,
              right: 0,
              child: IgnorePointer(
                ignoring: !showBar,
                child: AnimatedSlide(
                  offset: showBar ? Offset.zero : const Offset(0, -1),
                  duration: _barAnimation,
                  curve: Curves.easeOutCubic,
                  child: AnimatedOpacity(
                    opacity: showBar ? 1 : 0,
                    duration: _barAnimation,
                    child: _buildTopBar(),
                  ),
                ),
              ),
            ),

            // bottom bar: slides up from the bottom, together with the top bar
            if (_pages.isNotEmpty)
              Positioned(
                bottom: 0,
                left: 0,
                right: 0,
                child: IgnorePointer(
                  ignoring: !showBar,
                  child: AnimatedSlide(
                    offset: showBar ? Offset.zero : const Offset(0, 1),
                    duration: _barAnimation,
                    curve: Curves.easeOutCubic,
                    child: AnimatedOpacity(
                      opacity: showBar ? 1 : 0,
                      duration: _barAnimation,
                      child: _buildBottomBar(),
                    ),
                  ),
                ),
              ),
          ],
        ),
      );
    }

  Widget _buildTopBar() {
    return Container(
      decoration: const BoxDecoration(
        color: _pageColor,
        boxShadow: [
          BoxShadow(
            color: Color(0x1F000000), // light shadow so the bar is visible
            blurRadius: 10,
            offset: Offset(0, 2),
          ),
        ],
      ),
      child: SafeArea(
        bottom: false,
        child: SizedBox(
          height: _barHeight,
          child: Row(
            children: [
              const SizedBox(width: 4),
              IconButton(
                icon: const Icon(Icons.arrow_back, color: Colors.black),
                onPressed: () => Navigator.pop(context),
              ),
              Expanded(
                child: Text(
                  widget.book.title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: GoogleFonts.breeSerif(
                    fontSize: 16,
                    color: Colors.black,
                  ),
                ),
              ),
              IconButton(
                icon: const Icon(Icons.menu_book_rounded, color: Colors.black),
                onPressed: _pages.isEmpty
                    ? null
                    : () {
                        _hideTimer?.cancel();
                        _scaffoldKey.currentState?.openEndDrawer();
                      },
              ),
              const SizedBox(width: 4),
            ],
          ),
        ),
      ),
    );
  }

  void _scrubTo(int page) {
    final controller = _pageController;
    if (controller == null || !controller.hasClients) return;
    if (page == _currentPage) return;
    controller.jumpToPage(page);
  }

  Widget _buildBottomBar() {
    final int total = _pages.length;
    const Color accent = Color(0xFFE74265);

    return Container(
      decoration: const BoxDecoration(
        color: _pageColor,
        boxShadow: [
          BoxShadow(
            color: Color(0x1F000000), // light shadow above the bar
            blurRadius: 10,
            offset: Offset(0, -2),
          ),
        ],
      ),
      child: SafeArea(
        top: false,
        child: SizedBox(
          height: _bottomBarHeight,
          child: Row(
            children: [
              const SizedBox(width: 12),
              Expanded(
                child: SliderTheme(
                  data: SliderTheme.of(context).copyWith(
                    trackHeight: 3,
                    activeTrackColor: accent,
                    inactiveTrackColor: const Color(0xFFE3DCD3),
                    thumbColor: accent,
                    overlayColor: accent.withOpacity(0.12),
                    thumbShape: const RoundSliderThumbShape(
                      enabledThumbRadius: 8,
                    ),
                  ),
                  child: Slider(
                    value: _currentPage.clamp(0, total - 1).toDouble(),
                    min: 0,
                    max: math.max(1, total - 1).toDouble(),
                    // keep the bars open while the finger is on the slider
                    onChangeStart: (_) => _hideTimer?.cancel(),
                    onChanged: (v) => _scrubTo(v.round()),
                    onChangeEnd: (_) => _restartHideTimer(),
                  ),
                ),
              ),
              SizedBox(
                width: 76,
                child: Text(
                  '${_currentPage + 1} / $total',
                  textAlign: TextAlign.right,
                  style: GoogleFonts.figtree(
                    fontSize: 13,
                    color: Colors.black87,
                  ),
                ),
              ),
              const SizedBox(width: 20),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildLoader(String label) {
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const CircularProgressIndicator(),
          const SizedBox(height: 14),
          Text(label, style: GoogleFonts.figtree(fontSize: 13)),
        ],
      ),
    );
  }

  Widget _buildReader() {
    return LayoutBuilder(
      builder: (context, constraints) {
        final size = Size(constraints.maxWidth, constraints.maxHeight);

        if (_pagedSize != size && !_paginating) {
          WidgetsBinding.instance.addPostFrameCallback((_) => _paginate(size));
        }

        final controller = _pageController;
        if (_pages.isEmpty || controller == null) {
          return _buildLoader('Preparing pages…');
        }

        return GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTapUp: (details) {
            final x = details.localPosition.dx / size.width;
            if (x < 0.25) {
              _flip(-1);
            } else if (x > 0.75) {
              _flip(1);
            } else {
              _toggleBars(); // tap the middle: show / hide the top bar
            }
          },
          child: PageView.builder(
            key: ValueKey(_version),
            controller: controller,
            itemCount: _pages.length,
            onPageChanged: _onPageChanged,
            itemBuilder: (context, index) {
              return AnimatedBuilder(
                animation: controller,
                builder: (context, child) {
                  // how far this page is from the centre (0 = in view)
                  double current = controller.initialPage.toDouble();
                  if (controller.hasClients &&
                      controller.position.haveDimensions) {
                    current = controller.page ?? current;
                  }
                  final double d =
                      (current - index).abs().clamp(0.0, 1.0).toDouble();

                  // the small transition: fade + shrink slightly while sliding
                  return Opacity(
                    opacity: 1 - d * 0.35,
                    child: Transform.scale(
                      scale: 1 - d * 0.05,
                      child: child,
                    ),
                  );
                },
                child: _buildPage(index),
              );
            },
          ),
        );
      },
    );
  }

  Widget _buildPage(int index) {
    final page = _pages[index];

    return Padding(
      padding: const EdgeInsets.fromLTRB(_hPad, _topPad, _hPad, 0),
      child: Column(
        children: [
          Expanded(
            child: LayoutBuilder(
              builder: (context, box) {
                return ClipRect(
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    alignment: Alignment.topLeft,
                    child: SizedBox(
                      width: box.maxWidth,
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          for (int i = 0; i < page.items.length; i++)
                            Padding(
                              padding: EdgeInsets.only(
                                bottom: i == page.items.length - 1
                                    ? 0
                                    : (page.items[i].heading
                                        ? _headingGap
                                        : _paraGap),
                              ),
                              child: _PageText(
                                text: page.items[i].text,
                                style: page.items[i].heading
                                    ? _headingStyle
                                    : _bodyStyle,
                                align: (page.items[i].heading ||
                                        page.items[i].center)
                                    ? TextAlign.center
                                    : TextAlign.justify,
                                justifyAllLines: page.items[i].continues,
                              ),
                            ),
                        ],
                      ),
                    ),
                  ),
                );
              },
            ),
          ),
          _buildFooter(index),
          // SizedBox(
          //   height: _footerHeight,
          //   child: Align(
          //     alignment: Alignment.centerRight,
          //     child: Text(
          //       '${index + 1} / ${_pages.length}',
          //       style: GoogleFonts.figtree(
          //         fontSize: 11,
          //         color: const Color(0xFFA2A2A2),
          //       ),
          //     ),
          //   ),
          // ),
        ],
      ),
    );
  }

    Future<void> _cycleFooter() async {
    setState(() {
      _footerMode =
          _FooterMode.values[(_footerMode.index + 1) % _FooterMode.values.length];
    });
    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt(_footerKey, _footerMode.index);
  }

  Widget _buildFooter(int index) {
    final style = GoogleFonts.figtree(
      fontSize: 11,
      color: const Color(0xFFA2A2A2),
    );

    final int total = _pages.length;
    final int percent = ((index + 1) / total * 100).round().clamp(0, 100);

    String leftText = '';
    if (_footerMode == _FooterMode.pageOfTotal) {
      leftText = 'Page ${index + 1} of $total';
    } else if (_footerMode == _FooterMode.leftInChapter) {
      final chapter = _pages[index].chapterIndex;
      int left = 0;
      for (int i = index + 1;
          i < total && _pages[i].chapterIndex == chapter;
          i++) {
        left++;
      }
      leftText = left == 0
          ? 'Last page of chapter'
          : '$left ${left == 1 ? 'page' : 'pages'} left in chapter';
    }

    return GestureDetector(
      behavior: HitTestBehavior.opaque, // the whole strip is tappable
      onTap: _cycleFooter,
      child: SizedBox(
        width: double.infinity, // stays full width even when empty
        height: _footerHeight,
        child: _footerMode == _FooterMode.hidden
            ? null
            : Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(leftText, style: style),
                  Text('$percent%', style: style),
                ],
              ),
      ),
    );
  }

  Widget _buildContentsDrawer() {
    final currentChapter = _pages[_currentPage].chapterIndex;

    return Drawer(
      backgroundColor: _pageColor,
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
              child: ListView.builder(
                itemCount: _chapters.length,
                itemBuilder: (context, i) {
                  final firstPage = _chapterFirstPage[i];
                  if (firstPage < 0) return const SizedBox.shrink();

                  final title = _chapters[i].title.isEmpty
                      ? 'Section ${i + 1}'
                      : _chapters[i].title;

                  return ListTile(
                    selected: currentChapter == i,
                    selectedColor: const Color(0xFFE74265),
                    title: Text(
                      title,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: GoogleFonts.figtree(fontSize: 14),
                    ),
                    trailing: Text(
                      '${firstPage + 1}',
                      style: GoogleFonts.figtree(
                        fontSize: 12,
                        color: const Color(0xFFA2A2A2),
                      ),
                    ),
                    onTap: () {
                      Navigator.pop(context);
                      _pageController?.jumpToPage(firstPage);
                    },
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ================================================================
// PAGE TEXT (justifies the last line of a paragraph that is cut
// off at the bottom of a page, since the sentence keeps going)
// ================================================================

class _PageText extends StatelessWidget {
  final String text;
  final TextStyle style;
  final TextAlign align;
  final bool justifyAllLines;

  const _PageText({
    required this.text,
    required this.style,
    required this.align,
    required this.justifyAllLines,
  });

  @override
  Widget build(BuildContext context) {
    if (!justifyAllLines) {
      return Text(
        text,
        textScaler: TextScaler.noScaling,
        textAlign: align,
        style: style,
      );
    }

    return LayoutBuilder(
      builder: (context, box) {
        final painter = TextPainter(
          text: TextSpan(text: text, style: style),
          textDirection: TextDirection.ltr,
        )..layout(maxWidth: box.maxWidth);

        // cut the text into the same lines the painter produced
        final lineTexts = <String>[];
        double y = 0;
        for (final line in painter.computeLineMetrics()) {
          final pos = painter.getPositionForOffset(
            Offset(1, y + line.height / 2),
          );
          final range = painter.getLineBoundary(pos);
          final s = text.substring(range.start, range.end).trim();
          if (s.isNotEmpty) lineTexts.add(s);
          y += line.height;
        }
        painter.dispose();

        return Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            for (final l in lineTexts)
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  for (final w in l.split(' '))
                    Text(
                      w,
                      softWrap: false,
                      textScaler: TextScaler.noScaling,
                      style: style,
                    ),
                ],
              ),
          ],
        );
      },
    );
  }
}