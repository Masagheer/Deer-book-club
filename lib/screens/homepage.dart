import 'dart:io';
import 'dart:convert';
import 'package:deer_bookclub_app/services/ad_gate.dart';
import 'package:deer_bookclub_app/services/safety_service.dart';
import 'package:deer_bookclub_app/services/auth_social_service.dart';
import 'package:deer_bookclub_app/screens/Auth/choose_username_page.dart';
import 'package:deer_bookclub_app/screens/Auth/privacy_policy_sheet.dart';
import 'package:deer_bookclub_app/services/goodreads/goodreads_import_announcer.dart';
import 'package:deer_bookclub_app/screens/bookclub/create_new_bookclub.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:file_picker/file_picker.dart';
import 'package:image_picker/image_picker.dart';
import 'package:path_provider/path_provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:deer_bookclub_app/models/book.dart';
import 'package:deer_bookclub_app/controllers/library_edit_controller.dart';
import 'package:deer_bookclub_app/widgets/buttons/gradient_button.dart';
import 'package:deer_bookclub_app/widgets/buttons/secondary_button.dart';
import 'package:deer_bookclub_app/widgets/Fields/search_bar.dart';
import 'package:deer_bookclub_app/widgets/empty_state.dart';
import 'package:deer_bookclub_app/widgets/curved_navbar_controller.dart';
import 'package:deer_bookclub_app/widgets/headers/main_header_tab.dart';
import 'package:deer_bookclub_app/widgets/cards/book_thumbnail.dart';
import 'package:deer_bookclub_app/widgets/cards/book_card.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:deer_bookclub_app/services/network_guard.dart';
import 'package:deer_bookclub_app/services/phone_paths.dart';
import 'package:deer_bookclub_app/services/profile_cache_service.dart';
import 'package:deer_bookclub_app/widgets/cards/streak_card.dart';
import 'package:deer_bookclub_app/widgets/year_end/year_end_card.dart';
import 'package:deer_bookclub_app/widgets/popups/app_feedback.dart';
import 'package:deer_bookclub_app/widgets/avatars/user_avatar.dart';
import 'package:deer_bookclub_app/screens/epub/epub_reader_page.dart';
import 'package:deer_bookclub_app/screens/edit_book_page.dart';
import 'package:deer_bookclub_app/services/epub_metadata.dart';
import 'package:deer_bookclub_app/widgets/theme/app_colors.dart';

void openPersonalBook(BuildContext context, Book book) {
  Navigator.push(
    context,
    MaterialPageRoute(builder: (_) => EpubReaderPage(book: book)),
  );
}

class HomePage extends StatefulWidget {
  const HomePage({super.key});

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  int selectedIndex = 0;
  bool isMenuOpen = false;

  int bookCount = 0;
  List<String> bookPathsList = [];
  bool isLoadingBooks = true;
  List<Book> books = [];

  // find books functions
  // final Function(String, List<Book>) onSearch;
  List<Book> searchResults = [];
  bool isSearching = false;
  String? avatarUrl;
  String? avatarFilePath;

  // get username of current user
  final username = Supabase.instance.client.auth.currentUser?.userMetadata?['username'];

  // Whose library this screen shows. Captured once, so a save that happens
  // while switching accounts can't land in the other account's library.
  final String _userId =
      Supabase.instance.client.auth.currentUser?.id ?? 'guest';

  String get _pathsKey => 'deerbooks_$_userId';
  String get _metadataKey => 'deerbooks_metadata_$_userId';

  Future<Directory> _userBooksDirectory() async {
    final dir = await getApplicationDocumentsDirectory();
    return Directory('${dir.path}/deerbooks/users/$_userId')
        .create(recursive: true);
  }

  // Books added before accounts were separated belong to whoever opens the
  // app first. Their files stay where they are.
  Future<void> _claimOldLibrary(SharedPreferences prefs) async {
    final old = prefs.getStringList('deerbooks_metadata');
    if (old == null || _userId == 'guest') return;
    if (!prefs.containsKey(_metadataKey)) {
      await prefs.setStringList(_metadataKey, old);
      await prefs.setStringList(
          _pathsKey, prefs.getStringList('deerbooks') ?? []);
    }
    await prefs.remove('deerbooks_metadata');
    await prefs.remove('deerbooks');
  }

  // Shared "hold to edit/delete" state — see library_edit_controller.dart.
  final LibraryEditController _editController = LibraryEditController();

  // Lets us find the trash button's on-screen position so drag proximity
  // (glow/scale/rotate) can be computed while a book is being dragged.
  final GlobalKey _binKey = GlobalKey();

  @override
  void initState() {
    super.initState();
    _loadBooks();
    _loadProfile();
    GoodreadsImportAnnouncer.instance.homeOpened();
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      await _checkSafety();
      // after our own rules, so two questions never sit on top of each other
      if (mounted) await AdGate.askConsent();
    });
  }

  /// People who signed up before the community rules existed agree to them here.
  Future<void> _checkSafety() async {
    if (_userId == 'guest' || !mounted) return;
    // The app was closed before a new Google or Apple account got its username.
    if (SocialAuthService.needsUsername) {
      Navigator.pushAndRemoveUntil(
        context,
        MaterialPageRoute(builder: (_) => const ChooseUsernamePage()),
        (route) => false,
      );
      return;
    }
    SafetyService.loadBlocked().then<void>((_) {}, onError: (Object e) {
      debugPrint('BLOCKED PEOPLE ERROR: $e'); // offline: tried again next time
    });
    if (SafetyService.hasAcceptedTerms) return;
    if (await showPrivacyPolicySheet(context, mustAgree: true) != true) return;
    try {
      await SafetyService.acceptTerms();
    } catch (e) {
      debugPrint('ACCEPT TERMS ERROR: $e'); // offline: asked again next time
    }
  }

  Future<void> _loadProfile() async {
    final user = Supabase.instance.client.auth.currentUser;
    if (user == null) return;

    try {
      var profile = await ProfileCacheService.load(user.id);
      if (profile != null) {
        print('HOMEPAGE PROFILE: loaded from local cache');
      } else {
        final online = await NetworkGuard.hasInternet;
        if (online) {
          profile = await Supabase.instance.client
              .from('profiles')
              .select()
              .eq('id', user.id)
              .single();
          profile['email'] = user.email;
          await ProfileCacheService.save(user.id, profile);
          print('HOMEPAGE PROFILE: loaded from Supabase and cached');
        }
      }

      final loadedProfile = profile ?? await ProfileCacheService.load(user.id);
      final loadedAvatarUrl = loadedProfile?['avatar_url'] as String?;
      // bundled defaults ('pfp3') have nothing to download
      final loadedAvatarFilePath = !AvatarRef.isCustom(loadedAvatarUrl)
          ? null
          : await ProfileCacheService.cacheAvatarFromUrl(
              user.id,
              loadedAvatarUrl!,
            );

      if (!mounted) return;
      setState(() {
        avatarUrl = loadedAvatarUrl;
        avatarFilePath = loadedAvatarFilePath;
      });
    } catch (error, stackTrace) {
      debugPrint('HOMEPAGE PROFILE LOAD ERROR: $error');
      print(stackTrace);
    }
  }

  @override
  void dispose() {
    _editController.dispose();
    super.dispose();
  }

  Future<String?> _pickEpubFile() async {
    final result = await FilePicker.pickFiles(
      type: FileType.custom,
      allowedExtensions: ['epub'],
    );
    if (result == null || result.files.single.path == null) return null;
    return result.files.single.path;
  }

  Future<String?> _saveEpubLocally(String originalPath) async {
    final booksDirectory = await _userBooksDirectory();
    final fileName = originalPath.split('/').last;
    final newPath = '${booksDirectory.path}/$fileName';
    final newFile = await File(originalPath).copy(newPath);
    return newFile.path;
  }

  Future<void> _loadBooks() async {
    print("🔵 LOAD BOOKS: started");

    try {
      print("📖 LOAD BOOKS: reading metadata...");

      final loadedBooks = await _loadBookMetadata();

      print("✅ LOAD BOOKS: metadata returned");
      print("📚 LOAD BOOKS: found ${loadedBooks.length} books");

      for (final book in loadedBooks) {
        print("   → ${book.title}");
      }

      if (!mounted) {
        print("⚠️ LOAD BOOKS: widget is no longer mounted");
        return;
      }

      print("🔄 LOAD BOOKS: calling setState...");

      setState(() {
        books = loadedBooks;
        bookPathsList = loadedBooks.map((book) => book.path).toList();
        bookCount = loadedBooks.length;
        isLoadingBooks = false;
      });

      print("✅ LOAD BOOKS: setState finished");
      print("📚 LOAD BOOKS: books state now = ${books.length}");

    } catch (e, stackTrace) {
      debugPrint("❌ LOAD BOOKS ERROR: $e");
      print(stackTrace);

      if (!mounted) return;

      setState(() {
        isLoadingBooks = false;
      });
    }
  }

  Future<Book> loadBookMetadata(String path) async {
    final book = await readEpubMetadata(path);

    String? coverPath;
    if (book.coverJpg != null) {
      final booksDirectory = await _userBooksDirectory();
      final fileName = path.split('/').last.replaceAll('.epub', '');
      final coverFile =
          File('${booksDirectory.path}/${fileName}_cover.jpg');
      await coverFile.writeAsBytes(book.coverJpg!);
      coverPath = coverFile.path;
    }

    return Book(
      path: path,
      title: book.title,
      author: book.author,
      coverPath: coverPath,
    );
  }

  Future<void> addBook() async {
    print("🟢 ADD BOOK: started");

    final pickedPath = await _pickEpubFile();

    if (pickedPath == null) {
      print("🔴 ADD BOOK: no file selected");
      return;
    }

    print("📁 ADD BOOK: picked $pickedPath");

    try {
      print("📦 ADD BOOK: saving EPUB locally...");

      final savedPath = await _saveEpubLocally(pickedPath);

      if (savedPath == null) {
        print("🔴 ADD BOOK: savedPath is null");
        return;
      }

      print("✅ ADD BOOK: saved at $savedPath");

      if (books.any((book) => book.path == savedPath)) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text("This book is already in your library")),
          );
        }
        return;
      }

      print("📖 ADD BOOK: extracting metadata...");

      final newBook = await loadBookMetadata(savedPath);

      print("✅ ADD BOOK: metadata loaded");
      print("   TITLE: ${newBook.title}");
      print("   AUTHOR: ${newBook.author}");
      print("   COVER: ${newBook.coverPath}");

      print("📚 ADD BOOK: books before adding = ${books.length}");

      final updated = [...books, newBook];

      print("📚 ADD BOOK: books after adding = ${updated.length}");

      print("💾 ADD BOOK: persisting metadata...");

      await _persist(updated);

      print("✅ ADD BOOK: metadata persisted");

      print("🔄 ADD BOOK: calling _loadBooks()...");

      await _loadBooks();

      print("✅ ADD BOOK: _loadBooks() finished");
      print("📚 ADD BOOK: current books = ${books.length}");

    } catch (e, stackTrace) {
      debugPrint("❌ ADD BOOK ERROR: $e");
      print(stackTrace);
    }
  }

  Future<List<Book>> _loadBookMetadata() async {
    print("🟡 METADATA: getting SharedPreferences...");

    final prefs = await SharedPreferences.getInstance();

    await _claimOldLibrary(prefs);
    final savedBooks = prefs.getStringList(_metadataKey) ?? [];

    print(
      "🟡 METADATA: SharedPreferences contains "
      "${savedBooks.length} entries",
    );

    // an update can move the app's folder on iPhones (see phone_paths.dart)
    final base = (await getApplicationDocumentsDirectory()).path;
    final books = savedBooks.map((bookJson) {
      final book = Book.fromJson(jsonDecode(bookJson));
      final cover = book.coverPath;
      return book.copyWith(
        path: movedPath(book.path, base: base, folder: 'deerbooks'),
        coverPath: cover == null
            ? null
            : movedPath(cover, base: base, folder: 'deerbooks'),
      );
    }).toList();

    print("🟢 METADATA: decoded ${books.length} books");

    return books;
  }

  Future<void> _persist(List<Book> updatedBooks) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setStringList(
      _pathsKey,
      updatedBooks.map((b) => b.path).toList(),
    );
    await prefs.setStringList(
      _metadataKey,
      updatedBooks.map((b) => jsonEncode(b.toJson())).toList(),
    );
  }

  /// Called by HomepageBooks *after* it has finished animating the item(s)
  /// out of the AnimatedList. This is where persistence + actual file
  /// cleanup happens.
  Future<void> _onBooksChanged(List<Book> updatedBooks) async {
    final removed =
        books.where((b) => !updatedBooks.any((u) => u.path == b.path));

    for (final book in removed) {
      try {
        final epubFile = File(book.path);
        if (await epubFile.exists()) await epubFile.delete();
        if (book.coverPath != null) {
          final coverFile = File(book.coverPath!);
          if (await coverFile.exists()) await coverFile.delete();
        }
      } catch (e) {
        print("Couldn't clean up file for ${book.path}: $e");
      }
    }

    await _persist(updatedBooks);

    if (!mounted) return;
    setState(() {
      books = updatedBooks;
      bookPathsList = updatedBooks.map((b) => b.path).toList();
      bookCount = updatedBooks.length;
    });
  }

  Future<void> _onEditCover(String bookPath) async {
    final index = books.indexWhere((b) => b.path == bookPath);
    if (index == -1) return;
    final book = books[index];
    _editController.exitEditMode();

    final edit = await Navigator.push<BookEdit>(
      context,
      MaterialPageRoute(builder: (_) => EditBookPage(book: book)),
    );
    if (edit == null || !mounted) return;

    if (edit.delete) {
      _editController.requestDelete({bookPath}); // same animation + undo as the bin
      return;
    }

    var coverPath = book.coverPath;
    if (edit.cover != null) {
      final dir = await _userBooksDirectory();
      // a new name each time, so the old cached image isn't shown
      final target =
          '${dir.path}/cover_${DateTime.now().millisecondsSinceEpoch}.jpg';
      coverPath = (await edit.cover!.copy(target)).path;
      if (book.coverPath != null) {
        final old = File(book.coverPath!);
        if (await old.exists()) await old.delete();
      }
    }

    final updated = [...books];
    updated[index] = book.copyWith(title: edit.title, coverPath: coverPath);
    await _persist(updated);
    if (!mounted) return;
    setState(() => books = updated);
  }

  /// Computes how close a dragged book is to the trash button and updates
  /// the controller so the button (and anything else listening) can react.
  void _handleDragUpdateGlobal(Offset globalPosition) {
    final binContext = _binKey.currentContext;
    if (binContext == null) return;
    final box = binContext.findRenderObject() as RenderBox;
    final binCenter = box.localToGlobal(box.size.center(Offset.zero));
    final distance = (globalPosition - binCenter).distance;
    const reactRadius = 260.0; // start glowing within this many px
    final proximity = 1 - (distance / reactRadius).clamp(0.0, 1.0);
    _editController.updateDragProximity(proximity, globalPosition);
  }

  @override
  Widget build(BuildContext context) {
    print("🏠 HOMEPAGE BUILD: ${books.length} books");

    return LibraryEditScope(
      controller: _editController,
      child: Scaffold(
        resizeToAvoidBottomInset: false,
        backgroundColor: context.colors.page,
        body: Stack(
          children: [
            SafeArea(
              child: GestureDetector(
                // Tap empty space to back out of edit mode.
                behavior: HitTestBehavior.translucent,
                onTap: () {
                  if (_editController.isEditMode) {
                    _editController.exitEditMode();
                  }
                },
                child: SingleChildScrollView(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 24),
                    child: Column(
                      children: [
                        const SizedBox(height: 69),
                        CustomBookSearchBar(
                          placeholder: "Search your Library",
                          filter: true,
                          books: books,
                          onSearch: (searchWord, foundBooks) {
                            final searching = searchWord.trim().isNotEmpty;
                            if (searching) _editController.exitEditMode();
                            setState(() {
                              searchResults = foundBooks;
                              isSearching = searching;
                            });
                          },
                        ),
                        const SizedBox(height: 14),

                        if (isSearching && searchResults.isEmpty)
                          const HomepageEmptyState(messageText: "No Books Found")
                        else if (isSearching)
                          HomepageSearch(searchResults: searchResults)
                        else ...[
                          const YearEndCards(
                              padding: EdgeInsets.only(bottom: 14)),
                          const AppFeedbackCard(),
                          if (isLoadingBooks)
                            const Center(child: CircularProgressIndicator())
                          else if (books.isEmpty) ...[
                            const StreakCard(),
                            HomepageEmptyState(onUploadBook: addBook),
                          ] else
                            HomepageBooks(
                              books: books,
                              controller: _editController,
                              onBooksChanged: _onBooksChanged,
                              onEditCover: _onEditCover,
                              onDragUpdateGlobal: _handleDragUpdateGlobal,
                              streakCard: const StreakCard(),
                            ),
                        ],
                      ],
                    ),
                  ),
                ),
              ),
            ),

            CurvedNavbar(
              selectedIndex: selectedIndex,
              onChanged: (index) => setState(() => selectedIndex = index),
              onUploadBook: addBook,
              controller: _editController,
              binKey: _binKey,
            ),

            MainHeaderTab(
              pageName: "Home",
              avatarUrl: avatarUrl,
              avatarFilePath: avatarFilePath,
              onAccountReturned: _loadProfile,
              ),
          ],
        ),
      ),
    );
  }
}

class HomepageEmptyState extends StatelessWidget {
  final VoidCallback? onUploadBook; // null = no buttons
  final String? messageText;

  const HomepageEmptyState({
    super.key,
    this.onUploadBook,
    this.messageText,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        const SizedBox(height: 75),
        EmptyState(
          message: messageText ?? "You don't have any\n books yet",
          imageURL: 'assets/empty_states/No_books_empty_crop.png',
        ),
        if (onUploadBook != null) ...[
          const SizedBox(height: 75),
          GradientButton(label: "Upload Ebook", onPressed: onUploadBook!),
          const SizedBox(height: 9),
          SecondaryButton(
            label: "Create Bookclub",
            onPressed: () {
              Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => CreateNewBookclubPage()),
              );
            },
          ),
        ],
      ],
    );
  }
}

class HomepageBooks extends StatefulWidget {
  final List<Book> books;
  final LibraryEditController controller;
  final Future<void> Function(List<Book> updatedBooks) onBooksChanged;
  final void Function(String bookPath) onEditCover;
  final void Function(Offset globalPosition) onDragUpdateGlobal;
  final Widget streakCard;

  const HomepageBooks({
    super.key,
    required this.books,
    required this.controller,
    required this.onBooksChanged,
    required this.onEditCover,
    required this.onDragUpdateGlobal,
    required this.streakCard,
  });

  @override
  State<HomepageBooks> createState() => _HomepageBooksState();
}

class _PendingRemoval {
  final Book book;
  final int index;
  _PendingRemoval(this.book, this.index);
}

class _HomepageBooksState extends State<HomepageBooks> {
  final GlobalKey<AnimatedListState> _listKey = GlobalKey<AnimatedListState>();
  late List<Book> _currentlyReading;
  List<_PendingRemoval> _pending = [];
  int _snackbarGeneration = 0;
  int showBookclub = 0;
  final ScrollController _bookclubController = ScrollController();
  String? editingBookPath;
  static const int _recentLimit = 6;

  final List<Map<String, dynamic>> bookclubs = [
    {
      "bookclub_name": "Deer Bookclub",
      "books": [
        {
          "title": "One Dark Window",
          "author": "Rachel Gillig",
          "cover": "assets/bookcover.png",
        },
        {
          "title": "House of Hollow",
          "author": "Stephen King",
          "cover": "assets/bookcover4.png",
        },
        {
          "title": "The Likeness",
          "author": "Tana French",
          "cover": "assets/bookcover5.png",
        },
      ]
    },
    {
      "bookclub_name": "Second bookclub",
      "books": [
        {
          "title": "One Dark Window",
          "author": "Rachel Gillig",
          "cover": "assets/bookcover.png",
        },
        {
          "title": "You Like It Darker",
          "author": "Stephen King",
          "cover": "assets/bookcover2.png",
        },
        {
          "title": "How to sell a haunted house",
          "author": "Grady Hendrix",
          "cover": "assets/bookcover6.png",
        },
      ]
    },
    {
      "bookclub_name": "Three bookclub",
      "books": [
        {
          "title": "You Like It Darker",
          "author": "Stephen King",
          "cover": "assets/bookcover2.png",
        },
        {
          "title": "How to sell a haunted house",
          "author": "Grady Hendrix",
          "cover": "assets/bookcover6.png",
        },
      ]
    }
  ];

  @override
  void initState() {
    super.initState();
    _currentlyReading = List.of(widget.books);
    // _currentlyReading = widget.books.take(7).toList();
    widget.controller.registerDeleteHandler(_handleDelete);
  }

  @override
  void didUpdateWidget(covariant HomepageBooks oldWidget) {
    super.didUpdateWidget(oldWidget);

    final oldBooks = oldWidget.books;
    final newBooks = widget.books;

    // Nothing changed.
    if (_samePaths(oldBooks, newBooks)) {
      return;
    }

    // Local deletion animations already updated the AnimatedList. When the
    // parent reports the persisted result, do not remove those same indices
    // a second time.
    if (_samePaths(_currentlyReading, newBooks)) {
      return;
    }

    // -----------------------------
    // BOOK WAS ADDED
    // -----------------------------

    if (newBooks.length > oldBooks.length) {
      // final oldRecent = oldBooks.take(_recentLimit).toList();
      final newRecent = newBooks.take(_recentLimit).toList();

      final addedBooks = newBooks.where(
        (newBook) => !oldBooks.any(
          (oldBook) => oldBook.path == newBook.path,
        ),
      );

      setState(() {
        _currentlyReading = List.of(newBooks);
      });

      // Only animate the addition if the new book actually
      // belongs in the top/recent section.
      for (final book in addedBooks) {
        final index = newRecent.indexWhere(
          (b) => b.path == book.path,
        );

        if (index != -1 && index < _recentLimit) {
          _listKey.currentState?.insertItem(
            index,
            duration: const Duration(milliseconds: 350),
          );
        }
      }

      return;
    }

    // -----------------------------
    // BOOK WAS REMOVED
    // -----------------------------

    if (newBooks.length < oldBooks.length) {
      final oldRecent = oldBooks.take(_recentLimit).toList();
      // final newRecent = newBooks.take(_recentLimit).toList();

      final removedBooks = oldBooks.where(
        (oldBook) => !newBooks.any(
          (newBook) => newBook.path == oldBook.path,
        ),
      );

      final removals = <_PendingRemoval>[];

      for (final book in removedBooks) {
        final index = oldRecent.indexWhere(
          (b) => b.path == book.path,
        );

        // Only AnimatedList items get an AnimatedList removal.
        if (index != -1) {
          removals.add(
            _PendingRemoval(book, index),
          );
        }
      }

      removals.sort(
        (a, b) => b.index.compareTo(a.index),
      );

      setState(() {
        _currentlyReading = List.of(newBooks);
      });

      for (final removal in removals) {
        _listKey.currentState?.removeItem(
          removal.index,
          (context, animation) =>
              _buildRemovedItem(removal.book, animation),
          duration: const Duration(milliseconds: 380),
        );
      }

      return;
    }

    // -----------------------------
    // SAME NUMBER OF BOOKS
    // -----------------------------
    // This is probably a cover edit or metadata update.

    setState(() {
      _currentlyReading = List.of(newBooks);
    });
  }

  bool _samePaths(List<Book> a, List<Book> b) {
    if (a.length != b.length) return false;

    for (var i = 0; i < a.length; i++) {
      if (a[i].path != b[i].path) return false;
      if (a[i].coverPath != b[i].coverPath) return false;
      if (a[i].title != b[i].title) return false;
    }

    return true;
  }

  @override
  void dispose() {
    widget.controller.unregisterDeleteHandler();
    _bookclubController.dispose();
    // If a deletion is still pending undo when this page goes away,
    // commit it rather than silently losing it.
    if (_pending.isNotEmpty) {
      widget.onBooksChanged(List.of(_currentlyReading));
    }
    super.dispose();
  }

  Future<void> _handleDelete(Set<String> paths) async {
    if (paths.isEmpty) return;
    HapticFeedback.mediumImpact();

    final removals = <_PendingRemoval>[];
    for (final path in paths) {
      final idx = _currentlyReading.indexWhere((b) => b.path == path);
      if (idx != -1) removals.add(_PendingRemoval(_currentlyReading[idx], idx));
    }
    if (removals.isEmpty) return;
    removals.sort((a, b) => b.index.compareTo(a.index));

    // Dismissible must disappear during this synchronous callback. Waiting
    // for persistence or the previous snackbar leaves the dismissed widget
    // in the tree and triggers Flutter's Dismissible assertion.
    setState(() {
      for (final removal in removals) {
        _currentlyReading.removeAt(removal.index);
      }
    });

    for (final removal in removals) {
      if (removal.index < _recentLimit) {
        _listKey.currentState?.removeItem(
          removal.index,
          (context, animation) =>
              _buildRemovedItem(removal.book, animation),
          duration: const Duration(milliseconds: 380),
        );
      }
    }

    _pending = [..._pending, ...removals];
    _showUndoSnackbar(_pending.length);
  }

  void _showUndoSnackbar(int count) {
    if (!mounted) return;
    final generation = ++_snackbarGeneration;
    final messenger = ScaffoldMessenger.of(context);
    messenger.hideCurrentSnackBar();
    messenger
        .showSnackBar(
      SnackBar(
        behavior: SnackBarBehavior.floating,
        backgroundColor: context.pick(const Color(0xFF2A2A2A), const Color(0xFF4A4A4A)),
        duration: const Duration(seconds: 2),
        margin: const EdgeInsets.only(bottom: 90, left: 24, right: 24),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(14),
        ),
        content: Text(
          count == 1 ? "Book removed" : "$count books removed",
          style: const TextStyle(color: Colors.white),
        ),
        action: SnackBarAction(
          label: "UNDO",
          textColor: const Color(0xFFFF7A94),
          onPressed: _undoPending,
        ),
      ),
    )
        .closed
        .then((reason) {
      // Any close that isn't "the user tapped Undo" means the deletion
      // stands — commit it (persist + clean up the actual files).
      if (reason != SnackBarClosedReason.action &&
          generation == _snackbarGeneration) {
        _commitPending();
      }
    });
  }

  void _undoPending() {
    if (_pending.isEmpty) return;
    _snackbarGeneration++;
    HapticFeedback.selectionClick();
    final toRestore = List<_PendingRemoval>.from(_pending)
      ..sort((a, b) => a.index.compareTo(b.index));
    setState(() {
      for (final removal in toRestore) {
        final insertAt = removal.index.clamp(0, _currentlyReading.length);
        _currentlyReading.insert(insertAt, removal.book);

        if (insertAt < _recentLimit) {
          _listKey.currentState?.insertItem(
            insertAt,
            duration: const Duration(milliseconds: 320),
          );
        }
      }
    });
    _pending = [];
  }

  Future<void> _commitPending() async {
    if (_pending.isEmpty) return;
    _pending = [];
    await widget.onBooksChanged(List.of(_currentlyReading));
  }

  Widget _buildRemovedItem(Book book, Animation<double> animation) {
    final curved = CurvedAnimation(parent: animation, curve: Curves.easeOutCubic);
    return SizeTransition(
      sizeFactor: curved,
      axis: Axis.horizontal,
      child: FadeTransition(
        opacity: curved,
        child: ScaleTransition(
          scale: Tween(begin: 1.0, end: 0.55).animate(curved),
          child: Padding(
            padding: const EdgeInsets.only(left: 14),
            child: BookThumbnail(
              bookPath: book.path,
              bookTitle: book.title,
              bookAuthor: book.author,
              bookCoverURL: book.coverPath,
              progress: 0.6,
              onClick: () {},
            ),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.start,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const SizedBox(height: 10),
          Text(
            "Currently reading",
            style: GoogleFonts.breeSerif(color: context.colors.text, fontSize: 13),
          ),
          const SizedBox(height: 10),

          // Currently reading — AnimatedList so removing a book slides
          // the rest in to fill the gap instead of just snapping.
          Transform.translate(
            offset: const Offset(-24, 0),
            child: SizedBox(
              width: MediaQuery.of(context).size.width,
              height: 250,
              child: AnimatedList(
                key: _listKey,
                scrollDirection: Axis.horizontal,
                clipBehavior: Clip.none,
                padding: const EdgeInsets.only(right: 24),
                initialItemCount: _currentlyReading.take(_recentLimit).toList().length,
                itemBuilder: (context, index, animation) {
                  final book = _currentlyReading.take(_recentLimit).toList()[index];
                  final fadeIn =
                      CurvedAnimation(parent: animation, curve: Curves.easeOut);
                  return FadeTransition(
                    opacity: fadeIn,
                    child: Padding(
                      padding: EdgeInsets.only(left: index == 0 ? 24 : 14),
                      child: BookThumbnail(
                        bookPath: book.path,
                        bookTitle: book.title,
                        bookAuthor: book.author,
                        bookCoverURL: book.coverPath,
                        progress: 0.6,
                        index: index,
                        onClick: () => openPersonalBook(context, book),
                        onEditCover: widget.onEditCover,
                        onDragUpdateGlobal: widget.onDragUpdateGlobal,
                      ),
                    ),
                  );
                },
              ),
            ),
          ),

          // Bookclub tabs
          // Transform.translate(
          //   offset: const Offset(-24, 0),
          //   child: SizedBox(
          //     width: MediaQuery.of(context).size.width,
          //     height: 50,
          //     child: ListView.builder(
          //       scrollDirection: Axis.horizontal,
          //       clipBehavior: Clip.none,
          //       padding: const EdgeInsets.only(right: 1),
          //       itemCount: bookclubs.length,
          //       controller: _bookclubController,
          //       itemBuilder: (context, index) {
          //         final bookclub = bookclubs[index];
          //         return Padding(
          //           padding: EdgeInsets.only(left: index == 0 ? 11 : 0),
          //           child: TextButton(
          //             onPressed: () {
          //               setState(() => showBookclub = index);
          //               _bookclubController.animateTo(
          //                 index * 120,
          //                 duration: const Duration(milliseconds: 300),
          //                 curve: Curves.easeOut,
          //               );
          //             },
          //             child: Text(
          //               bookclub["bookclub_name"],
          //               style: GoogleFonts.breeSerif(
          //                   fontSize: 20, color: Colors.black),
          //             ),
          //           ),
          //         );
          //       },
          //     ),
          //   ),
          // ),

          // AnimatedSwitcher(
          //   duration: const Duration(milliseconds: 350),
          //   transitionBuilder: (child, animation) {
          //     final slideAnimation = Tween<Offset>(
          //       begin: const Offset(0.05, 0),
          //       end: Offset.zero,
          //     ).animate(animation);
          //     return FadeTransition(
          //       opacity: animation,
          //       child: SlideTransition(position: slideAnimation, child: child),
          //     );
          //   },
          //   child: Transform.translate(
          //     key: ValueKey(showBookclub),
          //     offset: const Offset(-24, 0),
          //     child: SizedBox(
          //       width: MediaQuery.of(context).size.width,
          //       height: 270,
          //       child: ListView.builder(
          //         scrollDirection: Axis.horizontal,
          //         clipBehavior: Clip.none,
          //         padding: const EdgeInsets.only(right: 10),
          //         itemCount: (bookclubs[showBookclub]["books"] as List).length,
          //         itemBuilder: (context, index) {
          //           final clubBooks =
          //               bookclubs[showBookclub]["books"] as List;
          //           final book = clubBooks[index];
          //           return Padding(
          //             padding: EdgeInsets.only(left: index == 0 ? 24 : 14),
          //             child: BookThumbnail(
          //               bookPath: 'club-${showBookclub}-$index',
          //               bookTitle: book["title"]!,
          //               bookAuthor: book["author"]!,
          //               bookCoverURL: book["cover"] as String,
          //               progress: 0.47,
          //               onClick: () {},
          //             ),
          //           );
          //         },
          //       ),
          //     ),
          //   ),
          // ),

          const SizedBox(height: 15),
          Divider(color: context.colors.divider),
          const SizedBox(height: 15),

          widget.streakCard,
          const SizedBox(height: 15),

          AnimatedBuilder(
            animation: widget.controller,
            builder: (context, _){
              return Column(
                children: [
                  for (final book in _currentlyReading.skip(_recentLimit))
                    // handle delete
                    Dismissible(
                      key: ValueKey(book.path),
                      direction: DismissDirection.endToStart,
                      background: Container(
                        alignment: Alignment.centerRight,
                        padding: const EdgeInsets.only(right: 30),
                        decoration: BoxDecoration(
                          color: Colors.red,
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: const Icon(
                          Icons.delete,
                          color: Colors.white,
                        ),
                      ),
                      
                      onDismissed: (direction) {
                        print("LIST OF BOOKS ${book.path}");
                        print("LIST OF CURRENTLY READING: ${_currentlyReading}");
                        _handleDelete({book.path});
                      },
                      child: BookCard(
                        bookPath: book.path, 
                        title: book.title, 
                        author: book.author, 
                        bookCover: book.coverPath,
                        progress: 0.5, 
                        onClick: () {
                          if (widget.controller.isEditMode) {
                            widget.controller.toggleSelected(book.path);
                          } else {
                            openPersonalBook(context, book);
                          }
                        },
                        onLongPress: () {
                          // setState(() {
                          //   editingBookPath = book.path;
                          // });
                          widget.controller.beginHoldAndDrag(book.path);
                          print("LONG PRESS - SHOULD SELECT BOOKCARD");
                          
                        },
                        // isEditMode: editingBookPath == book.path,
                        isEditMode: widget.controller.isEditMode,
                        isSelected: widget.controller.isSelected(book.path),
                        onEditCover: widget.onEditCover,
                      ),
                    ),
                ],
              );
            },
          ),

          
          // BookCard(
          //   title: "One Dark Window",
          //   author: "Rachel Gillig",
          //   bookCover: 'assets/bookcover.png',
          //   progress: 0.36,
          //   clubImage: 'assets/bookclub-pfp.png',
          // ),
          // BookCard(
          //   title: "One Dark Window",
          //   author: "Rachel Gillig",
          //   bookCover: 'assets/bookcover.png',
          //   progress: 0.50,
          // ),
          const SizedBox(height: 160),
        ],
      ),
    );
  }
}

class HomepageSearch extends StatefulWidget {
  final List<Book> searchResults;

  const HomepageSearch({
    super.key,
    required this.searchResults,
  });

  @override
  State<HomepageSearch> createState() => _HomepageSearchState();
}

class _HomepageSearchState extends State<HomepageSearch> {
  // final List<Book> books;

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.start,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const SizedBox(height: 10),
          for (final result in widget.searchResults)
            BookCard(
              bookPath: result.path,
              title: result.title,
              author: result.author,
              bookCover: result.coverPath,
              progress: 0.36,
              // clubImage: 'assets/bookclub-pfp.png',
              onClick: () => openPersonalBook(context, result),
              isEditMode: false,
            ),

          // Transform.translate(
          //   offset: const Offset(-24, 0),
          //   child: SizedBox(
          //     width: MediaQuery.of(context).size.width,
          //     height: 250,
          //     child: AnimatedList(
          //       key: _listKey,
          //       scrollDirection: Axis.horizontal,
          //       clipBehavior: Clip.none,
          //       padding: const EdgeInsets.only(right: 24),
          //       initialItemCount: _currentlyReading.length,
          //       itemBuilder: (context, index, animation) {
          //         final book = _currentlyReading[index];
          //         final fadeIn =
          //             CurvedAnimation(parent: animation, curve: Curves.easeOut);
          //         return FadeTransition(
          //           opacity: fadeIn,
          //           child: Padding(
          //             padding: EdgeInsets.only(left: index == 0 ? 24 : 14),
          //             child: BookThumbnail(
          //               bookPath: book.path,
          //               bookTitle: book.title,
          //               bookAuthor: book.author,
          //               bookCoverURL: book.coverPath,
          //               progress: 0.6,
          //               index: index,
          //               onClick: () {},
          //               onEditCover: widget.onEditCover,
          //               onDragUpdateGlobal: widget.onDragUpdateGlobal,
          //             ),
          //           ),
          //         );
          //       },
          //     ),
          //   ),
          // ),

          // Divider(color: const Color(0xFFE6E6E6)),
          // const SizedBox(height: 15),
          // for (final book in widget.searchResults){
          //   print(book.title);
          // },
          // BookCard(
          //   title: "One Dark Window",
          //   author: "Rachel Gillig",
          //   bookCover: 'assets/bookcover.png',
          //   progress: 0.36,
          //   clubImage: 'assets/bookclub-pfp.png',
          // ),
          // BookCard(
          //   title: "One Dark Window",
          //   author: "Rachel Gillig",
          //   bookCover: 'assets/bookcover.png',
          //   progress: 0.50,
          // ),
          const SizedBox(height: 160),
        ],
      ),
    );
  }
}