import 'dart:io';
import 'dart:convert';
import 'package:deer_bookclub_app/services/safety_service.dart';
import 'package:deer_bookclub_app/services/auth_social_service.dart';
import 'package:deer_bookclub_app/screens/Auth/choose_username_page.dart';
import 'package:deer_bookclub_app/screens/Auth/privacy_policy_sheet.dart';
import 'package:deer_bookclub_app/services/goodreads/goodreads_import_announcer.dart';
import 'package:deer_bookclub_app/models/club_draft.dart';
import 'package:deer_bookclub_app/models/home_club.dart';
import 'package:deer_bookclub_app/screens/Onboarding/bookclub/discover_bookclubs_page.dart';
import 'package:deer_bookclub_app/screens/bookclub/completion/book_completion_service.dart';
import 'package:deer_bookclub_app/screens/bookclub/completion/past_book_page.dart';
import 'package:deer_bookclub_app/screens/Onboarding/bookclub/create_club_flow.dart';
import 'package:deer_bookclub_app/screens/epub/reader/copies/own_copies.dart';
import 'package:deer_bookclub_app/services/bookclub_service.dart';
import 'package:deer_bookclub_app/services/my_clubs_service.dart';
import 'package:deer_bookclub_app/widgets/home/home_book.dart';
import 'package:deer_bookclub_app/widgets/home/home_club_tabs.dart';
import 'package:deer_bookclub_app/widgets/home/home_join.dart';
import 'package:deer_bookclub_app/widgets/home/home_news.dart';
import 'package:deer_bookclub_app/widgets/home/home_section.dart';
import 'package:deer_bookclub_app/widgets/home/home_streak.dart';
import 'package:deer_bookclub_app/widgets/popups/bookclub_join_popup.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:deer_bookclub_app/widgets/books/pick_book_file.dart';
import 'package:deer_bookclub_app/screens/epub/reader/copies/epub_check.dart';
import 'package:path_provider/path_provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:deer_bookclub_app/models/book.dart';
import 'package:deer_bookclub_app/controllers/library_edit_controller.dart';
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
import 'package:deer_bookclub_app/screens/year_end/year_end_page.dart';
import 'package:deer_bookclub_app/services/home_news_service.dart';
import 'package:deer_bookclub_app/services/year_end_service.dart';
import 'package:deer_bookclub_app/widgets/popups/app_feedback.dart';
import 'package:deer_bookclub_app/widgets/avatars/user_avatar.dart';
import 'package:deer_bookclub_app/screens/epub/epub_reader_page.dart';
import 'package:deer_bookclub_app/screens/edit_book_page.dart';
import 'package:deer_bookclub_app/services/epub_metadata.dart';
import 'package:deer_bookclub_app/widgets/theme/app_colors.dart';

class HomePage extends StatefulWidget {
  const HomePage({super.key});

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> with WidgetsBindingObserver {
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

  MyClubs? _clubs; // null = not loaded yet
  List<ClubPreview>? _suggested; // null = not loaded yet
  HomeNewsData _news = const HomeNewsData();
  int _visit = 0; // goes up when I come back to the page
  Map<String, double> _parts = {}; // how far I am in my own books, by path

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
    WidgetsBinding.instance.addObserver(this);
    _loadBooks();
    _loadProfile();
    _loadClubs();
    YearEndService.changes.addListener(_loadNews);
    GoodreadsImportAnnouncer.instance.homeOpened();
    WidgetsBinding.instance.addPostFrameCallback((_) => _checkSafety());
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
    WidgetsBinding.instance.removeObserver(this);
    YearEndService.changes.removeListener(_loadNews);
    _editController.dispose();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state != AppLifecycleState.resumed) return;
    setState(() => _visit++);
    _loadClubs();
  }

  // ---------------------------------------------------------------------------
  // BOOKCLUBS: mine with their books, and public ones to join
  // ---------------------------------------------------------------------------

  /// What was saved last time shows first, then the fresh answer replaces it.
  Future<void> _loadClubs() async {
    if (_userId == 'guest') return;
    if (_clubs == null) {
      final saved = await MyClubsService.cached();
      if (!mounted) return;
      if (saved != null && _clubs == null) setState(() => _clubs = saved);
    }
    await Future.wait([
      MyClubsService.fetch().then((c) {
        if (!mounted) return null;
        setState(() => _clubs = c);
        return _loadNews();
      }).catchError((Object e) {
        debugPrint('HOME CLUBS ERROR: $e'); // offline: keep what's there
      }),
      BookclubService.find().then((found) {
        if (mounted) setState(() => _suggested = found);
      }).catchError((Object e) {
        debugPrint('SUGGESTED CLUBS ERROR: $e');
      }),
    ]);
  }

  Future<void> _loadNews() async {
    final clubs = _clubs;
    if (clubs == null) return;
    final news = await HomeNewsService.fetch(clubs.clubs);
    if (mounted) setState(() => _news = news);
  }

  void _openClubBook(HomeClub club, HomeClubBook item) => item.reading
      ? _go(EpubReaderPage(book: item.book))
      : _openFinished(club, item);

  /// Opens a page, and shows what changed there after coming back.
  Future<void> _go(Widget page) async {
    await Navigator.push(context, MaterialPageRoute(builder: (_) => page));
    await _refresh();
  }

  Future<void> _refresh() async {
    if (!mounted) return;
    _loadParts();
    // the reader sends the last progress while it closes
    await Future.delayed(const Duration(milliseconds: 800));
    if (!mounted) return;
    setState(() => _visit++);
    await _loadClubs();
  }

  Future<void> _openClub(String id) async {
    await openBookclub(context, id);
    await _refresh();
  }

  Future<void> _createClub() async {
    if (await openCreateClub(context)) await _refresh();
  }

  Future<void> _openFinished(HomeClub club, HomeClubBook item) async {
    try {
      final past = await BookCompletionService.loadPastBook(item.book.id!);
      if (!mounted) return;
      if (past != null) {
        return await _go(PastBookPage(past: past, canManage: club.canManage));
      }
    } catch (e) {
      debugPrint('OPEN PAST BOOK ERROR: $e');
      if (!mounted) return;
    }
    _openClub(club.id); // offline or gone: the club's page says more
  }

  // ---------------------------------------------------------------------------
  // SEARCH: my own books and the ones of my bookclubs
  // ---------------------------------------------------------------------------

  Map<String, (HomeClub, HomeClubBook)> get _clubBooks => {
        for (final c in _clubs?.clubs ?? const <HomeClub>[])
          for (final b in [?c.current, ...c.finished]) b.book.id!: (c, b),
      };

  List<Book> get _allBooks =>
      [...books, for (final (_, b) in _clubBooks.values) b.book];

  void _openFound(Book book) {
    final found = _clubBooks[book.id];
    if (found == null) {
      _go(EpubReaderPage(book: book));
    } else {
      _openClubBook(found.$1, found.$2);
    }
  }

  Future<void> _loadParts() async {
    final prefs = await SharedPreferences.getInstance();
    if (!mounted) return;
    setState(() => _parts = {
          for (final b in books)
            b.path: ?prefs.getDouble(Places.partKey(Places.localId(b.path))),
        });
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
      _loadParts();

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

    final String? pickedPath;
    try {
      pickedPath = await pickBookFile(context);
      if (pickedPath != null) await EpubCheck.canRead(pickedPath);
    } on EpubProblem catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(e.message)));
      }
      return;
    }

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
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
              content: Text("Couldn't add that book. Please try again.")),
        );
      }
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

  Widget _side(Widget child) => Padding(
        padding: const EdgeInsets.symmetric(horizontal: kHomeSide),
        child: child,
      );

  Widget _searchList() {
    final clubBooks = _clubBooks;
    return _side(Column(
      children: [
        const SizedBox(height: 10),
        for (final book in searchResults)
          BookCard(
            bookPath: book.path,
            title: book.title,
            author: book.author,
            bookCover: book.coverPath ?? book.coverUrl,
            progress: switch (clubBooks[book.id]) {
              null => _parts[book.path],
              (_, final b) => b.reading ? b.mine.value : null,
            },
            club: clubBooks[book.id]?.$1,
            onClick: () => _openFound(book),
            isEditMode: false,
          ),
      ],
    ));
  }

  /// Everything below the search bar. A part without anything to show leaves
  /// itself out or offers a next step; the sad book is for searches only.
  List<Widget> _sections() {
    final mine = _clubs;
    final clubs = mine?.clubs ?? const <HomeClub>[];
    final suggested = _suggested;

    return [
      if (!isLoadingBooks)
        HomepageBooks(
          books: books,
          clubBooks: mine?.toRead ?? const [],
          onOpenClubBook: _openClubBook,
          onAdd: addBook,
          parts: _parts,
          controller: _editController,
          onBooksChanged: _onBooksChanged,
          onEditCover: _onEditCover,
          onDragUpdateGlobal: _handleDragUpdateGlobal,
          onOpen: (book) => _go(EpubReaderPage(book: book)),
        ),

      const SizedBox(height: 28),
      _side(HomeStreak(visit: _visit)),
      _side(const AppFeedbackCard()),

      if (clubs.isNotEmpty) ...[
        HomeClubTabs(
          clubs: clubs,
          people: mine!.people,
          onOpenClub: (club) => _openClub(club.id),
          onOpenBook: _openClubBook,
        ),
        HomeNews(
          clubs: clubs,
          data: _news,
          onOpenRound: (round) => _go(YearEndPage(clubId: round.clubId)),
          onOpenClub: (club) => _openClub(club.id),
          onOpenBook: _openClubBook,
        ),
      ],

      if (suggested != null)
        HomeSection(
          title: 'Bookclubs to join',
          action: suggested.isEmpty ? null : 'See all',
          onAction: () => _go(const DiscoverBookclubsPage(firstTime: false)),
          child: suggested.isEmpty
              ? HomeActionCard(
                  icon: Icons.group_add_rounded,
                  title: 'Start a bookclub',
                  text: clubs.isEmpty
                      ? 'There are no public bookclubs to join yet. Yours could be the first.'
                      : 'No new public bookclubs right now. They show up here.',
                  onTap: _createClub,
                )
              : ClubsToJoin(
                  clubs: suggested.take(8).toList(),
                  onOpen: (club) => _openClub(club.id),
                ),
        ),
    ];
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
                  // the last things stay clear of the bar and its plus button
                  padding: const EdgeInsets.only(bottom: 180),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      const SizedBox(height: 69),
                      _side(
                        CustomBookSearchBar(
                          placeholder: "Search your Library",
                          filter: true,
                          books: _allBooks,
                          onSearch: (searchWord, foundBooks) {
                            final searching = searchWord.trim().isNotEmpty;
                            if (searching) _editController.exitEditMode();
                            setState(() {
                              searchResults = foundBooks;
                              isSearching = searching;
                            });
                          },
                        ),
                      ),
                      const SizedBox(height: 14),
                      if (isSearching && searchResults.isEmpty)
                        const Padding(
                          padding: EdgeInsets.only(top: 75),
                          child: EmptyState(
                            message: "No Books Found",
                            imageURL:
                                'assets/empty_states/No_books_empty_crop.png',
                          ),
                        )
                      else if (isSearching)
                        _searchList()
                      else
                        ..._sections(),
                    ],
                  ),
                ),
              ),
            ),

            CurvedNavbar(
              selectedIndex: selectedIndex,
              onChanged: (index) => setState(() => selectedIndex = index),
              onUploadBook: addBook,
              onBookclubCreated: _loadClubs,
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

/// What I read now: the books of my bookclubs and my own, in one row.
class HomepageBooks extends StatefulWidget {
  final List<Book> books;
  final List<(HomeClub, HomeClubBook)> clubBooks;
  final void Function(HomeClub club, HomeClubBook item) onOpenClubBook;
  final VoidCallback onAdd;
  final LibraryEditController controller;
  final Future<void> Function(List<Book> updatedBooks) onBooksChanged;
  final void Function(String bookPath) onEditCover;
  final void Function(Offset globalPosition) onDragUpdateGlobal;
  final void Function(Book book) onOpen;
  final Map<String, double> parts; // how far I am, by path

  const HomepageBooks({
    super.key,
    required this.books,
    required this.clubBooks,
    required this.onOpenClubBook,
    required this.onAdd,
    required this.controller,
    required this.onBooksChanged,
    required this.onEditCover,
    required this.onDragUpdateGlobal,
    required this.onOpen,
    required this.parts,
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
  final GlobalKey<SliverAnimatedListState> _listKey =
      GlobalKey<SliverAnimatedListState>();
  late List<Book> _currentlyReading;
  List<_PendingRemoval> _pending = [];
  int _snackbarGeneration = 0;
  bool _showAll = false; // also the books after the first few
  static const int _recentLimit = 6;
  static const _coverWidth = 132.0; // BookThumbnail's own size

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
          textColor: context.colors.tone(const Color(0xFFFF7A94)),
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
            padding: const EdgeInsets.only(right: 14),
            child: BookThumbnail(
              bookPath: book.path,
              bookTitle: book.title,
              bookAuthor: book.author,
              bookCoverURL: book.coverPath,
              progress: widget.parts[book.path],
              onClick: () {},
            ),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final rest = _currentlyReading.skip(_recentLimit).toList();
    return HomeSection(
      title: 'Currently reading',
      action: rest.isEmpty
          ? null
          : _showAll
              ? 'Show less'
              : 'See all',
      onAction: () => setState(() => _showAll = !_showAll),
      child: Column(
        children: [
          // AnimatedList so removing a book slides the rest in to fill the
          // gap instead of just snapping.
          SizedBox(
            height: homeRowHeight(context, _coverWidth),
            child: CustomScrollView(
              scrollDirection: Axis.horizontal,
              clipBehavior: Clip.none,
              slivers: [
                const SliverToBoxAdapter(child: SizedBox(width: kHomeSide)),
                // the books my clubs read now, then my own
                SliverToBoxAdapter(
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      for (final (club, item) in widget.clubBooks)
                        Padding(
                          padding: const EdgeInsets.only(right: 14),
                          child: HomeBook(
                            book: item.book,
                            width: _coverWidth,
                            progress: item.mine.value,
                            showClub: true,
                            clubImage: club.imageUrl,
                            onTap: () => widget.controller.isEditMode
                                ? widget.controller.exitEditMode()
                                : widget.onOpenClubBook(club, item),
                          ),
                        ),
                    ],
                  ),
                ),
                SliverAnimatedList(
                  key: _listKey,
                  initialItemCount:
                      _currentlyReading.take(_recentLimit).length,
                  itemBuilder: (context, index, animation) {
                    final book = _currentlyReading[index];
                    return FadeTransition(
                      opacity: CurvedAnimation(
                          parent: animation, curve: Curves.easeOut),
                      child: Padding(
                        padding: const EdgeInsets.only(right: 14),
                        child: BookThumbnail(
                          bookPath: book.path,
                          bookTitle: book.title,
                          bookAuthor: book.author,
                          bookCoverURL: book.coverPath,
                          progress: widget.parts[book.path],
                          index: index,
                          onClick: () => widget.onOpen(book),
                          onEditCover: widget.onEditCover,
                          onDragUpdateGlobal: widget.onDragUpdateGlobal,
                        ),
                      ),
                    );
                  },
                ),
                SliverToBoxAdapter(
                  child: Align(
                    alignment: Alignment.topLeft,
                    child: Padding(
                      padding: const EdgeInsets.only(right: kHomeSide),
                      child:
                          AddBookTile(width: _coverWidth, onTap: widget.onAdd),
                    ),
                  ),
                ),
              ],
            ),
          ),
          if (_showAll)
            Padding(
              padding: const EdgeInsets.fromLTRB(kHomeSide, 14, kHomeSide, 0),
              child: AnimatedBuilder(
                animation: widget.controller,
                builder: (context, _) => Column(
                  children: [
                    for (final book in rest)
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
                          child: const Icon(Icons.delete, color: Colors.white),
                        ),
                        onDismissed: (_) => _handleDelete({book.path}),
                        child: BookCard(
                          bookPath: book.path,
                          title: book.title,
                          author: book.author,
                          bookCover: book.coverPath,
                          progress: widget.parts[book.path],
                          onClick: () => widget.controller.isEditMode
                              ? widget.controller.toggleSelected(book.path)
                              : widget.onOpen(book),
                          onLongPress: () =>
                              widget.controller.beginHoldAndDrag(book.path),
                          isEditMode: widget.controller.isEditMode,
                          isSelected: widget.controller.isSelected(book.path),
                          onEditCover: widget.onEditCover,
                        ),
                      ),
                  ],
                ),
              ),
            ),
        ],
      ),
    );
  }
}
