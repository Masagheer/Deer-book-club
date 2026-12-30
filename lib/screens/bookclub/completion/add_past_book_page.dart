import 'dart:async';

import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'package:deer_bookclub_app/widgets/Fields/app_search_bar.dart';

import 'book_completion_service.dart';
import 'open_library_service.dart';
import 'package:deer_bookclub_app/widgets/theme/app_colors.dart';

/// Returns true when a book was added.
class AddPastBookPage extends StatefulWidget {
  final String bookclubId;
  const AddPastBookPage({super.key, required this.bookclubId});

  @override
  State<AddPastBookPage> createState() => _AddPastBookPageState();
}

class _AddPastBookPageState extends State<AddPastBookPage> {
  static const pink = Color(0xFFE74265);

  final _search = TextEditingController();
  final _title = TextEditingController();
  final _author = TextEditingController();
  Timer? _debounce;

  List<OpenLibraryBook> _results = [];
  bool _loading = false;
  String? _error;

  OpenLibraryBook? _picked;
  bool _manual = false;
  DateTime? _start;
  DateTime? _finish;
  bool _saving = false;

  @override
  void dispose() {
    _debounce?.cancel();
    _search.dispose();
    _title.dispose();
    _author.dispose();
    super.dispose();
  }

  void _onChanged(String v) {
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 450), () => _run(v));
  }

  Future<void> _run(String q) async {
    if (q.trim().length < 2) {
      setState(() {
        _results = [];
        _loading = false;
        _error = null;
      });
      return;
    }
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final list = await OpenLibraryService.search(q);
      // The text changed while this was loading, so these are old results.
      if (!mounted || q != _search.text) return;
      setState(() {
        _results = list;
        _loading = false;
      });
    } catch (e) {
      if (!mounted || q != _search.text) return;
      setState(() {
        _loading = false;
        _error = 'Could not search. Check your connection.';
      });
    }
  }

  Future<void> _pickDate({required bool start}) async {
    final now = DateTime.now();
    final d = await showDatePicker(
      context: context,
      initialDate: (start ? _start : _finish) ?? now,
      firstDate: DateTime(1950),
      lastDate: now,
    );
    if (d == null) return;
    setState(() => start ? _start = d : _finish = d);
  }

  String _fmt(DateTime? d) => d == null
      ? 'Not set'
      : '${d.day}/${d.month}/${d.year}';

  Future<void> _add() async {
    final title = _picked?.title ?? _title.text.trim();
    final author = _picked?.author ?? _author.text.trim();
    if (title.isEmpty || _saving) return;

    if (_start != null && _finish != null && _start!.isAfter(_finish!)) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('The start date is after the finish date.')),
      );
      return;
    }

    setState(() => _saving = true);
    try {
      await BookCompletionService.addPastBook(
        bookclubId: widget.bookclubId,
        title: title,
        author: author,
        coverUrl: _picked?.coverUrl,
        externalSource: _picked == null ? null : 'openlibrary',
        externalId: _picked?.key,
        started: _start,
        finished: _finish,
        pages: _picked?.pages,
      );
      if (mounted) Navigator.pop(context, true);
    } on PostgrestException catch (e) {
      if (!mounted) return;
      setState(() => _saving = false);
      final msg = e.code == '23505'
          ? 'That book is already on your shelf.'
          : e.message.contains('not allowed')
              ? 'Only owners and admins can add books.'
              : 'Could not add the book.';
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(msg)));
    } catch (e) {
      debugPrint('ADD PAST BOOK ERROR: $e');
      if (!mounted) return;
      setState(() => _saving = false);
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Could not add the book.')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final inForm = _picked != null || _manual;
    return Scaffold(
      backgroundColor: context.colors.page,
      appBar: AppBar(
        backgroundColor: context.colors.page,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        iconTheme: IconThemeData(color: context.colors.text),
        title: Text('Add a past book',
            style: GoogleFonts.breeSerif(fontSize: 17, color: context.colors.text)),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: () {
            if (inForm) {
              setState(() {
                _picked = null;
                _manual = false;
              });
            } else {
              Navigator.pop(context, false);
            }
          },
        ),
      ),
      body: SafeArea(child: inForm ? _form() : _searchView()),
    );
  }

  // ---------------- search ----------------

  Widget _searchView() {
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 8),
          child: AppSearchBar(
            controller: _search,
            placeholder: 'Search by title or author',
            autofocus: true,
            onChanged: _onChanged,
            onSubmitted: _run,
          ),
        ),
        if (_loading) const LinearProgressIndicator(color: pink, minHeight: 2),
        Expanded(
          child: ListView(
            keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
            children: [
              if (_error != null)
                Padding(
                  padding: const EdgeInsets.all(24),
                  child: Text(_error!,
                      style: GoogleFonts.figtree(color: context.colors.accent)),
                ),
              for (final b in _results) _resultTile(b),
              Padding(
                padding: const EdgeInsets.all(12),
                child: TextButton(
                  onPressed: () => setState(() {
                    _manual = true;
                    _title.text = _search.text.trim();
                  }),
                  child: Text("Can't find it? Add it manually",
                      style: GoogleFonts.figtree(
                          color: context.colors.accent, fontWeight: FontWeight.w600)),
                ),
              ),
              Padding(
                padding: const EdgeInsets.only(bottom: 16),
                child: Center(
                  child: Text('Book data from Open Library',
                      style: GoogleFonts.figtree(fontSize: 11, color: context.colors.textFaint)),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _cover(String? url, double w, double h) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(6),
      child: SizedBox(
        width: w,
        height: h,
        child: url == null
            ? Image.asset('assets/bookplaceholder.png', fit: BoxFit.cover)
            : Image.network(url,
                fit: BoxFit.cover,
                errorBuilder: (_, __, ___) => Image.asset(
                    'assets/bookplaceholder.png',
                    fit: BoxFit.cover)),
      ),
    );
  }

  Widget _resultTile(OpenLibraryBook b) {
    return InkWell(
      onTap: () {
        FocusManager.instance.primaryFocus?.unfocus();
        setState(() => _picked = b);
      },
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
        child: Row(
          children: [
            _cover(b.coverUrl, 46, 68),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(b.title,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: GoogleFonts.breeSerif(fontSize: 14)),
                  Text(
                    b.year == null ? b.author : '${b.author}  •  ${b.year}',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: GoogleFonts.figtree(fontSize: 12, color: context.colors.textFaint),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ---------------- details ----------------

  Widget _form() {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Center(child: _cover(_picked?.coverUrl, 120, 180)),
          const SizedBox(height: 16),
          if (_picked != null) ...[
            Center(
              child: Text(_picked!.title,
                  textAlign: TextAlign.center,
                  style: GoogleFonts.breeSerif(fontSize: 18)),
            ),
            Center(
              child: Text(_picked!.author,
                  style: GoogleFonts.figtree(fontSize: 13, color: context.colors.textFaint)),
            ),
          ] else ...[
            TextField(
              controller: _title,
              cursorColor: context.colors.accent,
              textCapitalization: TextCapitalization.words,
              decoration: const InputDecoration(labelText: 'Title'),
            ),
            const SizedBox(height: 10),
            TextField(
              controller: _author,
              cursorColor: context.colors.accent,
              textCapitalization: TextCapitalization.words,
              decoration: const InputDecoration(labelText: 'Author'),
            ),
          ],
          const SizedBox(height: 24),
          Text('When did you read it? (optional)',
              style: GoogleFonts.breeSerif(fontSize: 15)),
          const SizedBox(height: 8),
          _dateRow('Started', _start, () => _pickDate(start: true),
              () => setState(() => _start = null)),
          _dateRow('Finished', _finish, () => _pickDate(start: false),
              () => setState(() => _finish = null)),
          const SizedBox(height: 8),
          Text(
            'Leave the finish date empty and it is added as finished today. '
            'Each member can rate it afterwards.',
            style: GoogleFonts.figtree(fontSize: 12, color: context.colors.textFaint, height: 1.4),
          ),
          const SizedBox(height: 24),
          SizedBox(
            width: double.infinity,
            height: 50,
            child: FilledButton(
              style: FilledButton.styleFrom(
                backgroundColor: pink,
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12)),
              ),
              onPressed: _saving ? null : _add,
              child: _saving
                  ? const SizedBox(
                      width: 20,
                      height: 20,
                      child: CircularProgressIndicator(
                          strokeWidth: 2, color: Colors.white))
                  : const Text('Add to past books'),
            ),
          ),
        ],
      ),
    );
  }

  Widget _dateRow(
      String label, DateTime? value, VoidCallback onPick, VoidCallback onClear) {
    return ListTile(
      contentPadding: EdgeInsets.zero,
      title: Text(label, style: GoogleFonts.figtree(fontSize: 14)),
      subtitle: Text(_fmt(value),
          style: GoogleFonts.figtree(
              fontSize: 13, color: value == null ? context.colors.textFaint : context.colors.text)),
      trailing: value == null
          ? const Icon(Icons.calendar_today_outlined, size: 20)
          : IconButton(icon: const Icon(Icons.close), onPressed: onClear),
      onTap: onPick,
    );
  }
}