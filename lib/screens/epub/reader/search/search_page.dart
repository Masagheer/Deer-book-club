import 'dart:async';

import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import '../models/reader_models.dart';
import '../models/reader_settings.dart';
import '../reader_config.dart';
import '../services/paginator.dart';
import 'search_service.dart';

/// Full-screen search. Pops with the [SearchResult] the reader tapped.
class ReaderSearchPage extends StatefulWidget {
  final ReaderPalette palette;
  final List<ReaderChapter> chapters;
  final List<ReaderPage> pages;
  final String Function(int page) sectionOf;
  final String initialQuery;
  final ValueChanged<String> onQuery;

  const ReaderSearchPage({
    super.key,
    required this.palette,
    required this.chapters,
    required this.pages,
    required this.sectionOf,
    required this.initialQuery,
    required this.onQuery,
  });

  @override
  State<ReaderSearchPage> createState() => _ReaderSearchPageState();
}

class _ReaderSearchPageState extends State<ReaderSearchPage> {
  late final TextEditingController _controller =
      TextEditingController(text: widget.initialQuery);
  Timer? _debounce;
  List<SearchResult> _results = [];
  String _searched = '';

  @override
  void initState() {
    super.initState();
    if (widget.initialQuery.trim().length >= 2) _run(widget.initialQuery);
  }

  @override
  void dispose() {
    _debounce?.cancel();
    _controller.dispose();
    super.dispose();
  }

  void _run(String q) {
    setState(() {
      _searched = q.trim();
      _results = SearchService.search(widget.chapters, q);
    });
  }

  void _onChanged(String v) {
    widget.onQuery(v);
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 300), () {
      if (mounted) _run(v);
    });
    setState(() {}); // shows / hides the clear button
  }

  @override
  Widget build(BuildContext context) {
    final p = widget.palette;

    String status;
    if (_controller.text.trim().length < 2) {
      status = 'Type at least 2 letters';
    } else if (_results.isEmpty) {
      status = 'No results';
    } else if (_results.length >= SearchService.maxResults) {
      status = '${SearchService.maxResults}+ results in book';
    } else {
      status = '${_results.length} results in book';
    }

    return Scaffold(
      backgroundColor: p.background,
      body: SafeArea(
        child: Column(
          children: [
            // search field
            Container(
              color: p.bar,
              padding: const EdgeInsets.fromLTRB(14, 10, 6, 10),
              child: Row(
                children: [
                  Expanded(
                    child: Container(
                      height: 44,
                      decoration: BoxDecoration(
                        color: p.text.withOpacity(0.08),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: TextField(
                        controller: _controller,
                        autofocus: widget.initialQuery.isEmpty,
                        textInputAction: TextInputAction.search,
                        cursorColor: ReaderConfig.accent,
                        style:
                            GoogleFonts.figtree(fontSize: 16, color: p.text),
                        onChanged: _onChanged,
                        onSubmitted: (v) => _run(v),
                        decoration: InputDecoration(
                          hintText: 'Search in book',
                          hintStyle: GoogleFonts.figtree(color: p.muted),
                          prefixIcon: Icon(Icons.search, color: p.muted),
                          suffixIcon: _controller.text.isEmpty
                              ? null
                              : IconButton(
                                  icon: Icon(Icons.cancel, color: p.muted),
                                  onPressed: () {
                                    _controller.clear();
                                    _onChanged('');
                                  },
                                ),
                          border: InputBorder.none,
                          contentPadding:
                              const EdgeInsets.symmetric(vertical: 12),
                        ),
                      ),
                    ),
                  ),
                  TextButton(
                    onPressed: () => Navigator.pop(context),
                    child: Text(
                      'Cancel',
                      style: GoogleFonts.figtree(
                        fontSize: 15,
                        color: ReaderConfig.accent,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            Divider(height: 1, color: p.track),

            // result count
            Container(
              width: double.infinity,
              padding: const EdgeInsets.fromLTRB(20, 14, 20, 10),
              child: Text(
                status,
                style: GoogleFonts.figtree(fontSize: 14, color: p.muted),
              ),
            ),

            // results
            Expanded(
              child: ListView.separated(
                keyboardDismissBehavior:
                    ScrollViewKeyboardDismissBehavior.onDrag,
                itemCount: _results.length,
                separatorBuilder: (_, __) => Divider(
                  height: 1,
                  indent: 56,
                  endIndent: 20,
                  color: p.track,
                ),
                itemBuilder: (context, i) => _resultTile(p, _results[i]),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _resultTile(ReaderPalette p, SearchResult r) {
    final page = Paginator.pageForChar(widget.pages, r.start);
    final section = widget.sectionOf(page);

    return InkWell(
      onTap: () {
        FocusManager.instance.primaryFocus?.unfocus();
        Navigator.pop(context, r);
      },
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 14, 20, 14),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.only(top: 2),
              child: Icon(Icons.search, color: p.muted, size: 22),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (section.isNotEmpty)
                    Text(
                      section,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: GoogleFonts.figtree(
                        fontSize: 15,
                        fontWeight: FontWeight.w700,
                        color: p.text,
                      ),
                    ),
                  Text(
                    'Page ${page + 1}',
                    style: GoogleFonts.figtree(fontSize: 13, color: p.muted),
                  ),
                  const SizedBox(height: 6),
                  RichText(
                    maxLines: 3,
                    overflow: TextOverflow.ellipsis,
                    text: TextSpan(
                      style: GoogleFonts.figtree(
                        fontSize: 14,
                        height: 1.35,
                        color: p.text.withOpacity(0.85),
                      ),
                      children: [
                        TextSpan(text: r.before),
                        TextSpan(
                          text: r.match,
                          style: const TextStyle(
                            backgroundColor: ReaderConfig.searchHit,
                          ),
                        ),
                        TextSpan(text: r.after),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}