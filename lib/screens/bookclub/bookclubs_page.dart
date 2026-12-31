import 'package:deer_bookclub_app/services/network_guard.dart';
import 'package:deer_bookclub_app/services/profile_cache_service.dart';
import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'create_new_bookclub.dart';
import 'bookclub_details_page.dart';

import 'package:deer_bookclub_app/widgets/Fields/search_bar.dart';
import 'package:deer_bookclub_app/widgets/empty_state.dart';
import 'package:deer_bookclub_app/widgets/curved_navbar_controller.dart';
import 'package:deer_bookclub_app/widgets/headers/main_header_tab.dart';
import 'package:deer_bookclub_app/widgets/buttons/plus_button.dart';
import 'package:deer_bookclub_app/widgets/cards/bookclub_card.dart';
import 'package:deer_bookclub_app/controllers/library_edit_controller.dart';
import 'package:deer_bookclub_app/widgets/popups/bookclub_join_popup.dart';
import 'package:deer_bookclub_app/main.dart';
import 'package:deer_bookclub_app/services/local_storage_service.dart';
import 'package:deer_bookclub_app/widgets/avatars/user_avatar.dart';
import 'package:deer_bookclub_app/widgets/theme/app_colors.dart';

class BookclubPage extends StatefulWidget {
  const BookclubPage({super.key});

  @override
  State<BookclubPage> createState() => _BookclubPageState();
}

class _BookclubPageState extends State<BookclubPage> {
  int selectedIndex = 1;

  // Clubs I'm an active member of (from bookclub_members)
  List<Map<String, dynamic>> bookclubs = [];
  bool isLoading = true;

  // Search (always live from Supabase, never cached)
  List<Map<String, dynamic>> searchResults = [];
  bool isSearching = false;
  bool isSearchLoading = false;
  String? searchError;
  int _searchGeneration = 0;
  String _lastQuery = '';

  final supabase = Supabase.instance.client;
  final _localStorage = LocalStorageService();

  String? avatarUrl;
  String? avatarFilePath;

  @override
  void initState() {
    super.initState();
    fetchBookclubs();
    loadProfileAvatr();

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      DeepLinkService.homeReady = true;
      DeepLinkService.openPending(context);
    });
  }

  Future<void> loadProfileAvatr() async {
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
          await ProfileCacheService.save(user.id, profile);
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
    } catch (error) {
      debugPrint("failed to load pfp: $error");
    }
  }

  // ---------------------------------------------------------------------------
  // MY BOOKCLUBS: ask bookclub_members which clubs I'm in, then load those clubs
  // ---------------------------------------------------------------------------
  /// Swaps the list of books being read for how many there are.
  Map<String, dynamic> _withReading(Map<String, dynamic> club) => {
        ...club,
        'reading': (club['bookclub_books'] as List?)?.length,
      }..remove('bookclub_books');

  Future<void> fetchBookclubs() async {
    try {
      final user = supabase.auth.currentUser;

      if (user == null) {
        if (!mounted) return;
        setState(() {
          bookclubs = [];
          isLoading = false;
        });
        return;
      }

      // the list from last time shows right away, then the fresh one replaces it
      if (isLoading) {
        final saved = await _localStorage.loadBookclubList(user.id);
        if (!mounted) return;
        if (saved.isNotEmpty) {
          setState(() {
            bookclubs = saved;
            isLoading = false;
          });
        }
      }

      // my memberships and the clubs they belong to, in one request
      final memberships = await supabase
          .from('bookclub_members')
          .select(
              'role, bookclubs(id, name, bio, image_url, owner_id, created_at, '
              'bookclub_books(id))')
          .eq('bookclubs.bookclub_books.status', 'reading')
          .eq('user_id', user.id)
          .eq('status', 'active');

      final fetched = [
        for (final m in memberships)
          if (m['bookclubs'] != null)
            _withReading({
              ...m['bookclubs'] as Map<String, dynamic>,
              'role': m['role'],
            }),
      ]..sort((a, b) =>
          (b['created_at'] as String).compareTo(a['created_at'] as String));

      await _localStorage.saveBookclubList(user.id, fetched);
      if (!mounted) return;
      setState(() {
        bookclubs = fetched;
        isLoading = false;
      });
    } catch (error) {
      debugPrint('Failed to fetch bookclubs: $error');
      if (!mounted) return;
      setState(() => isLoading = false);
    }
  }

  Future<void> openCreateBookclub() async {
    final online = await NetworkGuard.ensureOnline(context);
    if (!online || !mounted) return;

    await Navigator.push(
      context,
      MaterialPageRoute(builder: (context) => const CreateNewBookclubPage()),
    );

    await fetchBookclubs();
  }

  // ---------------------------------------------------------------------------
  // SEARCH: online only, straight from Supabase, no cache
  // ---------------------------------------------------------------------------
  Future<void> searchBookclubs(String searchWord) async {
    final requestGeneration = ++_searchGeneration;
    final query = searchWord.trim();
    _lastQuery = query;

    // Empty search = go back to showing my bookclubs
    if (query.isEmpty) {
      if (!mounted) return;
      setState(() {
        isSearching = false;
        isSearchLoading = false;
        searchError = null;
        searchResults = [];
      });
      return;
    }

    if (!mounted) return;
    setState(() {
      isSearching = true;
      isSearchLoading = true;
      searchError = null;
    });

    try {
      // 1. Search needs internet. No internet = clear message, no cache.
      final online = await NetworkGuard.hasInternet;
      if (requestGeneration != _searchGeneration || !mounted) return;

      if (!online) {
        setState(() {
          searchResults = [];
          isSearchLoading = false;
          searchError = 'No internet connection. Search needs internet.';
        });
        return;
      }

      // 2. Escape LIKE wildcards so typing % or _ doesn't match everything
      final escaped = query
          .replaceAll(r'\', r'\\')
          .replaceAll('%', r'\%')
          .replaceAll('_', r'\_');

      final user = supabase.auth.currentUser;

      // 3. The clubs, and in the same request my own role in each of them
      final response = await supabase
          .from('bookclubs')
          .select('id, name, bio, image_url, owner_id, created_at, '
              'bookclub_members(role), bookclub_books(id)')
          .ilike('name', '%$escaped%')
          .eq('bookclub_members.user_id', user?.id ?? '')
          .eq('bookclub_members.status', 'active')
          .eq('bookclub_books.status', 'reading')
          .order('created_at', ascending: false)
          .limit(50);

      if (requestGeneration != _searchGeneration || !mounted) return;

      final results = List<Map<String, dynamic>>.from(response);
      final rolesByClubId = <String, String>{};
      for (final club in results) {
        final mine = club.remove('bookclub_members') as List? ?? const [];
        if (mine.isNotEmpty) {
          rolesByClubId[club['id'] as String] = mine.first['role'] as String;
        }
      }

      final resultsWithRoles = results
          .map(
            (club) => {
              ..._withReading(club),
              // not in the club = 'none' (no edit pen)
              'role': rolesByClubId[club['id']] ??
                  (club['owner_id'] == user?.id ? 'owner' : 'none'),
            },
          )
          .toList();

      setState(() {
        searchResults = resultsWithRoles;
        isSearchLoading = false;
      });
    } catch (error) {
      debugPrint('BOOKCLUB SEARCH ERROR: $error');
      if (!mounted || requestGeneration != _searchGeneration) return;

      setState(() {
        searchResults = [];
        isSearchLoading = false;
        searchError = 'Could not search bookclubs. Check your connection.';
      });
    }
  }

  Future<void> refreshAfterReturn() async {
    await fetchBookclubs();
    // if you were looking at search results, redo the search too
    if (isSearching && _lastQuery.isNotEmpty) {
      await searchBookclubs(_lastQuery);
    }
  }

  @override
  void dispose() {
    _searchGeneration++;
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      resizeToAvoidBottomInset: false,
      backgroundColor: context.colors.page,
      body: Stack(
        children: [
          SafeArea(
            child: SingleChildScrollView(
              padding: const EdgeInsets.only(bottom: 180),
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 24),
                child: Column(
                  children: [
                    const SizedBox(height: 69),

                    CustomBookclubSearchBar(
                      placeholder: "Search for Bookclubs",
                      onSearch: searchBookclubs,
                    ),

                    if (isLoading)
                      const Padding(
                        padding: EdgeInsets.only(top: 100),
                        child: CircularProgressIndicator(),
                      )
                    else if (isSearching && isSearchLoading)
                      const Padding(
                        padding: EdgeInsets.only(top: 100),
                        child: CircularProgressIndicator(),
                      )
                    else if (isSearching && searchResults.isEmpty)
                      BookclubpageEmptyState(
                        onCreateBookclub: openCreateBookclub,
                        message: searchError ?? "No bookclubs found",
                      )
                    else if (!isSearching && bookclubs.isEmpty)
                      BookclubpageEmptyState(
                        onCreateBookclub: openCreateBookclub,
                      )
                    else
                      BookclubsListing(
                        bookclubs: isSearching ? searchResults : bookclubs,
                        onCreateBookclub: openCreateBookclub,
                        onRefresh: refreshAfterReturn,
                      ),
                  ],
                ),
              ),
            ),
          ),

          CurvedNavbar(
            controller: LibraryEditController(),
            selectedIndex: selectedIndex,
            onChanged: (index) {
              setState(() {
                selectedIndex = index;
              });
            },
            onUploadBook: () {},
            onBookclubCreated: fetchBookclubs,
          ),

          MainHeaderTab(
            pageName: "Bookclubs",
            avatarUrl: avatarUrl,
            avatarFilePath: avatarFilePath,
            onAccountReturned: loadProfileAvatr,
          ),
        ],
      ),
    );
  }
}

class BookclubpageEmptyState extends StatelessWidget {
  final VoidCallback onCreateBookclub;
  final String message;

  const BookclubpageEmptyState({
    super.key,
    required this.onCreateBookclub,
    this.message = "You don’t have any\n bookclubs yet",
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        const SizedBox(height: 75),
        EmptyState(
          message: message,
          imageURL: 'assets/empty_states/No_books_empty_crop.png',
        ),
        const SizedBox(height: 75),
        PlusButton(label: "Create a new bookclub", onTap: onCreateBookclub),
      ],
    );
  }
}

class BookclubsListing extends StatelessWidget {
  final List<Map<String, dynamic>> bookclubs;
  final VoidCallback onCreateBookclub;
  final Future<void> Function() onRefresh;

  const BookclubsListing({
    super.key,
    required this.bookclubs,
    required this.onCreateBookclub,
    required this.onRefresh,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        const SizedBox(height: 20),

        ...bookclubs.map((bookclub) {
          final String bookclubId = bookclub['id'] as String;
          final String bookclubName = bookclub['name'] as String;
          final String? imageUrl = bookclub['image_url'] as String?;
          final String role = bookclub['role'] as String;

          // Only owners and admins get the edit pen
          final bool canEdit = role == 'owner' || role == 'admin';

          return Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: BookclubCard(
              name: bookclubName,
              imageUrl: imageUrl,
              reading: bookclub['reading'] as int?,
              canEdit: canEdit,
              onTap: () async {
                await openBookclub(context, bookclubId);
                // came back (left the club, edited, etc.): reload
                await onRefresh();
              },
              // onTap: () async {
              //   await Navigator.push(
              //     context,
              //     MaterialPageRoute(
              //       builder: (context) => BookclubDetailsPage(bookclubId: bookclubId),
              //     ),
              //   );
              //   // came back (left the club, got approved, edited, etc.): reload
              //   await onRefresh();
              // },
            ),
          );
        }),

        const SizedBox(height: 10),

        PlusButton(label: "Create a new bookclub", onTap: onCreateBookclub),
      ],
    );
  }
}