import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:path_provider/path_provider.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'package:deer_bookclub_app/models/goodreads_book.dart';
import 'goodreads_csv_parser.dart';
import 'cover_resolver.dart';

enum ImportPhase {
  idle,
  validating,
  fileReady,
  parsing,
  matching,
  ready,
  saving,
  saved,
  failed,
}

enum ShelfFilter { all, read, reading, dnf, review }

/// Owns the whole import. It is a singleton that lives OUTSIDE the screens,
/// so leaving a screen does NOT stop the work (while the app is open).
/// The parsed books are saved to a small per-user draft file, so closing the
/// app and coming back resumes at the shelf. (It does not run after the OS
/// kills the app — that would need a platform background service.)
class GoodreadsImportController extends ChangeNotifier {
  GoodreadsImportController._();
  static final GoodreadsImportController instance =
      GoodreadsImportController._();

  ImportPhase phase = ImportPhase.idle;
  GoodreadsImportError? error;

  String? filePath;
  String? fileName;
  int fileSize = 0;

  double parseFraction = 0;
  int rowsChecked = 0;
  int matchedCount = 0; // books whose cover lookup has finished

  List<GoodreadsBook> books = [];
  int wantToRead = 0;
  int rowsTotal = 0;
  int duplicatesInFile = 0;

  int savedCount = 0;
  int saveTotal = 0;

  /// True once the user has left the "Finding your books" screen while the
  /// import was still going. GoodreadsImportAnnouncer then shows the result.
  bool inBackground = false;

  String? _userId;
  int _run = 0; // bumps to cancel stale async work
  Future<void>? _draftWrite; // the last queued one, null when idle
  DateTime _lastPersist = DateTime.fromMillisecondsSinceEpoch(0);

  SupabaseClient get _db => Supabase.instance.client;
  String? get _uid => _db.auth.currentUser?.id;

  // ── derived data ───────────────────────────────────────────────────────
  Iterable<GoodreadsBook> get _alive => books.where((b) => !b.removed);
  int get eligibleCount => _alive.where((b) => b.status != null).length;
  int get reviewCount => _alive.where((b) => b.status == null).length;
  int get duplicateCount => _alive.where((b) => b.duplicate).length;
  int get selectedCount => _alive.where(_canSave).length;
  int get discoveredCount => _alive.length;
  int countStatus(ImportStatus s) => _alive.where((b) => b.status == s).length;
  int get totalToMatch => books.length;
  bool get isRunning =>
      phase == ImportPhase.parsing || phase == ImportPhase.matching;

  /// A background import has ended and its owner hasn't been told yet.
  bool get hasUnannouncedResult =>
      inBackground &&
      _userId != null &&
      _userId == _uid &&
      (phase == ImportPhase.ready ||
          (phase == ImportPhase.failed && error != null));

  bool get hasResumable => phase == ImportPhase.ready && books.isNotEmpty;

  bool _canSave(GoodreadsBook b) =>
      b.selected && b.status != null && !b.removed && !b.duplicate && !b.imported;

  List<GoodreadsBook> filtered(ShelfFilter f, String query) {
    final q = normKey(query);
    return _alive.where((b) {
      final ok = switch (f) {
        ShelfFilter.all => true,
        ShelfFilter.read => b.status == ImportStatus.read,
        ShelfFilter.reading => b.status == ImportStatus.reading,
        ShelfFilter.dnf => b.status == ImportStatus.dnf,
        ShelfFilter.review => b.status == null,
      };
      if (!ok) return false;
      if (q.isEmpty) return true;
      return normKey(b.title).contains(q) || normKey(b.author).contains(q);
    }).toList();
  }

  int countFor(ShelfFilter f) => filtered(f, '').length;

  // ── user isolation ─────────────────────────────────────────────────────
  void _bindUser() {
    final uid = _uid;
    if (_userId != uid) {
      _run++;
      _clearMemory();
      _userId = uid;
    }
  }

  void _clearMemory() {
    phase = ImportPhase.idle;
    inBackground = false;
    error = null;
    filePath = null;
    fileName = null;
    fileSize = 0;
    parseFraction = 0;
    rowsChecked = 0;
    matchedCount = 0;
    books = [];
    wantToRead = 0;
    rowsTotal = 0;
    duplicatesInFile = 0;
    savedCount = 0;
    saveTotal = 0;
  }

  Future<void> reset() async {
    _bindUser();
    _run++;
    _clearMemory();
    await _deleteDraft();
    notifyListeners();
  }

  // ── step 1: choose + validate file ─────────────────────────────────────
  Future<void> selectFile(String path, String name, int size) async {
    _bindUser();
    _run++;
    _clearMemory();
    filePath = path;
    fileName = name;
    fileSize = size;
    phase = ImportPhase.validating;
    notifyListeners();
    try {
      await GoodreadsCsvParser.validate(path, size);
      phase = ImportPhase.fileReady;
    } on GoodreadsImportError catch (e) {
      error = e;
      phase = ImportPhase.failed;
    } catch (_) {
      error = const GoodreadsImportError(ImportErrorKind.invalid,
          'The file couldn\'t be read as CSV. Download a fresh copy and upload it without editing it.');
      phase = ImportPhase.failed;
    }
    notifyListeners();
  }

  // ── step 2: parse (isolate) → duplicates → covers ──────────────────────
  Future<void> start() async {
    _bindUser();
    final path = filePath;
    if (path == null) return;
    final run = ++_run;

    error = null;
    books = [];
    parseFraction = 0;
    rowsChecked = 0;
    matchedCount = 0;
    phase = ImportPhase.parsing;
    notifyListeners();

    try {
      final result = await GoodreadsCsvParser.parse(path, onProgress: (f, rows) {
        if (run != _run) return;
        parseFraction = f;
        rowsChecked = rows;
        notifyListeners();
      });
      if (run != _run) return;

      wantToRead = result.wantToRead;
      rowsTotal = result.rows;
      duplicatesInFile = result.duplicatesInFile;
      books = _sorted(result.books);
      for (final b in books) {
        b.selected = b.status != null; // ambiguous ones start unselected
      }

      if (books.isEmpty) {
        throw const GoodreadsImportError(ImportErrorKind.noEligible,
            'We couldn\'t find any books on your Read shelf in this file.');
      }

      phase = ImportPhase.matching;
      notifyListeners();

      await _markDuplicates();
      if (run != _run) return;
      await _persist(force: true);
      await _continueMatching(run);
    } on GoodreadsImportError catch (e) {
      if (run != _run) return;
      error = e;
      phase = ImportPhase.failed;
      notifyListeners();
    } catch (e) {
      debugPrint('IMPORT ERROR: $e');
      if (run != _run) return;
      error = const GoodreadsImportError(
          ImportErrorKind.parsing, 'Something went wrong while reading the file.');
      phase = ImportPhase.failed;
      notifyListeners();
    }
  }

  List<GoodreadsBook> _sorted(List<GoodreadsBook> list) {
    int rank(GoodreadsBook b) => switch (b.status) {
          ImportStatus.reading => 0,
          ImportStatus.read => 1,
          ImportStatus.dnf => 2,
          null => 3,
        };
    final copy = List<GoodreadsBook>.of(list);
    copy.sort((a, b) {
      final r = rank(a).compareTo(rank(b));
      if (r != 0) return r;
      final da = a.dateRead ?? '';
      final db = b.dateRead ?? '';
      if (da != db) return db.compareTo(da); // newest first, undated last
      return a.title.compareTo(b.title);
    });
    return copy;
  }

  Future<void> _continueMatching(int run) async {
    matchedCount = books.where((b) => b.coverChecked).length;
    phase = ImportPhase.matching;
    notifyListeners();

    await CoverResolver.resolveAll(
      books,
      cancelled: () => run != _run,
      onEach: (_) {
        if (run != _run) return;
        matchedCount++;
        notifyListeners();
        unawaited(_persist());
      },
    );
    if (run != _run) return;
    phase = ImportPhase.ready;
    notifyListeners();
    await _persist(force: true);
  }

  /// Books already in the user's library are excluded (never overwritten).
  Future<void> _markDuplicates() async {
    final uid = _uid;
    if (uid == null) return;
    try {
      final rows = await _db
          .from('user_books')
          .select('source, source_book_id, isbn13, title, author')
          .eq('user_id', uid)
          .limit(5000);
      final ids = <String>{};
      final isbns = <String>{};
      final keys = <String>{};
      for (final r in rows) {
        if (r['source'] == 'goodreads' && r['source_book_id'] != null) {
          ids.add(r['source_book_id'].toString());
        }
        if (r['isbn13'] != null) isbns.add(r['isbn13'].toString());
        keys.add('${normKey('${r['title']}')}|${normKey('${r['author']}')}');
      }
      for (final b in books) {
        b.duplicate = ids.contains(b.sourceId) ||
            (b.isbn13 != null && isbns.contains(b.isbn13)) ||
            keys.contains(b.matchKey);
        if (b.duplicate) b.selected = false;
      }
    } catch (e) {
      // Offline / table missing: continue. Saving uses "ignore duplicates",
      // so existing rows are never overwritten either way.
      debugPrint('DUPLICATE CHECK SKIPPED: $e');
    }
  }

  // ── background ─────────────────────────────────────────────────────────
  /// The user moved on. Works during the import, and also when it ended in the
  /// same moment: the listeners are told right away in that case.
  void moveToBackground() {
    if (inBackground) return;
    if (!isRunning && phase != ImportPhase.ready && phase != ImportPhase.failed) {
      return;
    }
    inBackground = true;
    notifyListeners();
    if (books.isNotEmpty) unawaited(_persist(force: true));
  }

  /// The user is watching the import again, or has been told how it ended.
  void leaveBackground() {
    if (!inBackground) return;
    inBackground = false;
    if (books.isNotEmpty) unawaited(_persist(force: true));
  }

  /// Picks up a background import that was cut off because the app was closed.
  Future<void> resumeBackgroundImport() => restoreDraft(onlyBackground: true);

  // ── review edits ───────────────────────────────────────────────────────
  void toggle(GoodreadsBook b) {
    if (b.duplicate || b.status == null) return;
    b.selected = !b.selected;
    notifyListeners();
    unawaited(_persist());
  }

  void setStatus(GoodreadsBook b, ImportStatus s) {
    b.status = s;
    if (!b.duplicate) b.selected = true;
    notifyListeners();
    unawaited(_persist(force: true));
  }

  void remove(GoodreadsBook b) {
    b.removed = true;
    b.selected = false;
    notifyListeners();
    unawaited(_persist(force: true));
  }

  void selectAllEligible(bool value) {
    for (final b in _alive) {
      if (b.status != null && !b.duplicate) b.selected = value;
    }
    notifyListeners();
    unawaited(_persist(force: true));
  }

  // ── step 3: write approved books (batched, idempotent) ─────────────────
  Future<void> saveSelected() async {
    _bindUser();
    final uid = _uid;
    if (uid == null) {
      throw const GoodreadsImportError(
          ImportErrorKind.saveFailed, 'You\'re signed out. Sign in and try again.');
    }
    final todo = books.where(_canSave).toList();
    savedCount = 0;
    saveTotal = todo.length;
    phase = ImportPhase.saving;
    notifyListeners();

    try {
      for (var i = 0; i < todo.length; i += 100) {
        final chunk = todo.sublist(i, i + 100 > todo.length ? todo.length : i + 100);
        // ignoreDuplicates => ON CONFLICT DO NOTHING: nothing already in the
        // library is ever overwritten, and a retry can't create duplicates.
        await _db.from('user_books').upsert(
              chunk.map((b) => b.toRow(uid)).toList(),
              onConflict: 'user_id,source,source_book_id',
              ignoreDuplicates: true,
            );
        for (final b in chunk) {
          b.imported = true;
        }
        savedCount += chunk.length;
        notifyListeners();
        await _persist(force: true);
      }
      phase = ImportPhase.saved;
      notifyListeners();
      await _deleteDraft();
    } catch (e) {
      debugPrint('IMPORT SAVE ERROR: $e');
      phase = ImportPhase.ready; // selection kept; retry continues
      notifyListeners();
      throw GoodreadsImportError(
          ImportErrorKind.saveFailed,
          'Added $savedCount of $saveTotal books. Your selection is saved, so you can try again.');
    }
  }

  // ── persistence (per user, device only) ────────────────────────────────
  // Uses the import's owner, not the active account: the import can still be
  // running after switching to another account.
  Future<File?> _draftFile() async {
    final uid = _userId;
    if (uid == null) return null;
    final dir = await getApplicationDocumentsDirectory();
    return File('${dir.path}/goodreads_import_$uid.json');
  }

  Future<void> _persist({bool force = false}) async {
    if (!force &&
        DateTime.now().difference(_lastPersist) < const Duration(seconds: 2)) {
      return;
    }
    _lastPersist = DateTime.now();
    // Everything is read before the first wait, so switching accounts can't
    // mix one account's books into another account's draft.
    final file = _draftFile();
    final draft = jsonEncode({
      'v': 1,
      'phase': phase.name,
      'inBackground': inBackground,
      'fileName': fileName,
      'fileSize': fileSize,
      'wantToRead': wantToRead,
      'rowsTotal': rowsTotal,
      'duplicatesInFile': duplicatesInFile,
      'books': books.map((b) => b.toJson()).toList(),
    });
    await _queued(() async {
      try {
        await (await file)?.writeAsString(draft);
      } catch (e) {
        debugPrint('IMPORT DRAFT SAVE ERROR: $e');
      }
    });
  }

  // Draft writes run one at a time, so two can't end up mixed in one file.
  Future<void> _queued(Future<void> Function() job) {
    final last = _draftWrite;
    final next = last == null ? job() : last.then((_) => job());
    _draftWrite = next;
    return next.whenComplete(() {
      if (identical(_draftWrite, next)) _draftWrite = null;
    });
  }

  Future<void> _deleteDraft() async {
    final file = _draftFile();
    await _queued(() async {
      try {
        final f = await file;
        if (f != null && await f.exists()) await f.delete();
      } catch (_) {}
    });
  }

  /// Call when the import screen opens: resumes an unfinished import.
  Future<void> restoreDraft({bool onlyBackground = false}) async {
    _bindUser();
    if (phase != ImportPhase.idle) return; // memory wins
    try {
      final f = await _draftFile();
      if (f == null || !await f.exists()) return;
      final m = jsonDecode(await f.readAsString()) as Map<String, dynamic>;
      if (phase != ImportPhase.idle) return; // a new import started meanwhile
      final background = m['inBackground'] == true;
      if (onlyBackground && !background) return;
      books = (m['books'] as List)
          .map((e) => GoodreadsBook.fromJson(Map<String, dynamic>.from(e as Map)))
          .toList();
      // drafts from older versions may hold other shelves: keep Read only
      books = books.where((b) => b.status == ImportStatus.read).toList();
      if (books.isEmpty) return;
      inBackground = background;
      fileName = m['fileName'] as String?;
      fileSize = (m['fileSize'] as num?)?.toInt() ?? 0;
      wantToRead = (m['wantToRead'] as num?)?.toInt() ?? 0;
      rowsTotal = (m['rowsTotal'] as num?)?.toInt() ?? 0;
      duplicatesInFile = (m['duplicatesInFile'] as num?)?.toInt() ?? 0;

      if (books.any((b) => !b.coverChecked)) {
        // interrupted while matching: carry on where it stopped
        notifyListeners();
        unawaited(_continueMatching(++_run));
      } else {
        phase = ImportPhase.ready;
        notifyListeners();
      }
    } catch (e) {
      debugPrint('IMPORT DRAFT RESTORE ERROR: $e');
      await _deleteDraft();
    }
  }
}
