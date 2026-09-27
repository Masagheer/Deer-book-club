import 'package:deer_bookclub_app/services/local_storage_service.dart';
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

class BookclubPage extends StatefulWidget {
  const BookclubPage({super.key});

  @override
  State<BookclubPage> createState() => _BookclubPageState();
}

class _BookclubPageState extends State<BookclubPage> {
  final LocalStorageService _localStorage = LocalStorageService();

  int selectedIndex = 1;

  bool isMenuOpen = false;

  List<Map<String, dynamic>> bookclubs = [];

  bool isLoading = true;

  final supabase = Supabase.instance.client;

  String? avatarUrl;
  String? avatarFilePath;

  @override
  void initState() {
    super.initState();
    fetchBookclubs();
    loadProfileAvatr();
  }

  Future<void> loadProfileAvatr() async{
    final user = Supabase.instance.client.auth.currentUser;
    if (user == null) return;

    try{
      var profile = await ProfileCacheService.load(user.id);
      if (profile != null){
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
      final loadedAvatarFilePath = loadedAvatarUrl == null || loadedAvatarUrl.isEmpty
          ? null
          : await ProfileCacheService.cacheAvatarFromUrl(
              user.id,
              loadedAvatarUrl,
            );

      if (!mounted) return;
      setState(() {
        avatarUrl = loadedAvatarUrl;
        avatarFilePath = loadedAvatarFilePath;
      });

    }catch (error){
      debugPrint("failed to load pfp: ${error}");
    }
  }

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

      final cachedBookclubs = await _localStorage.loadBookclubList(user.id);
      for (final cachedBookclub in cachedBookclubs) {
        final bookclubId = cachedBookclub['id'] as String?;
        if (bookclubId == null) continue;

        final cachedImagePath =
            await _localStorage.getBookclubImagePath(bookclubId);
        if (cachedImagePath != null) {
          cachedBookclub['image_url'] = cachedImagePath;
        }
      }

      if (cachedBookclubs.isNotEmpty && mounted) {
        setState(() {
          bookclubs = cachedBookclubs;
          isLoading = false;
        });
      }

      final response = await supabase
          .from('bookclub_members')
          .select('''
            role,
            bookclubs (
              id,
              name,
              bio,
              image_url,
              owner_id,
              created_at
            )
          ''')
          .eq('user_id', user.id)
          .eq('status', 'active');

      if (!mounted) return;

      final List<Map<String, dynamic>> fetchedBookclubs = [];

      for (final membership in response) {
        final bookclub = membership['bookclubs'];

        if (bookclub == null) {
          continue;
        }

        String? imageUrl = bookclub['image_url'] as String?;
        if (imageUrl != null && imageUrl.startsWith('http')) {
          final bookclubDirectory =
              await _localStorage.getBookclubDirectory(bookclub['id'] as String);
          imageUrl = await _localStorage.saveRemoteImageToFile(
                '${bookclubDirectory.path}/bookclub_image.jpg',
                imageUrl,
              ) ??
              imageUrl;
        }

        fetchedBookclubs.add({
          'id': bookclub['id'],
          'name': bookclub['name'],
          'bio': bookclub['bio'],
          'image_url': imageUrl,
          'owner_id': bookclub['owner_id'],
          'created_at': bookclub['created_at'],
          'role': membership['role'],
        });
      }

      await _localStorage.saveBookclubList(user.id, fetchedBookclubs);

      if (!mounted) return;

      setState(() {
        bookclubs = fetchedBookclubs;
        isLoading = false;
      });
    } on PostgrestException catch (error) {
      debugPrint(
        'Failed to fetch bookclubs: ${error.message}',
      );

      if (!mounted) return;

      setState(() {
        isLoading = false;
      });
    } catch (error) {
      debugPrint(
        'Failed to fetch bookclubs: $error',
      );

      if (!mounted) return;

      setState(() {
        isLoading = false;
      });
    }
  }

  Future<void> openCreateBookclub() async {
    final online = await NetworkGuard.ensureOnline(context);
    if (!online || !mounted) return;

    await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => const CreateNewBookclubPage(),
      ),
    );

    // Fetch the clubs again after returning from the
    // create-bookclub page.
    await fetchBookclubs();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      resizeToAvoidBottomInset: false,
      backgroundColor: Colors.white,
      body: Stack(
        children: [
          // Main scrollable content
          SafeArea(
            child: SingleChildScrollView(
              padding: const EdgeInsets.only(bottom: 180),
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 24,
                ),
                child: Column(
                  children: [
                    const SizedBox(height: 69),

                    // Search bar
                    CustomSearchBar(
                      placeholder: "Search for Bookclubs",
                      filter: false,
                      books: const [],
                      onSearch: (p0, p1) {},
                    ),

                    if (isLoading)
                      const Padding(
                        padding: EdgeInsets.only(
                          top: 100,
                        ),
                        child: CircularProgressIndicator(),
                      )
                    else if (bookclubs.isEmpty)
                      BookclubpageEmptyState(
                        onCreateBookclub: openCreateBookclub,
                      )
                    else
                      BookclubsListing(
                        bookclubs: bookclubs,
                        onCreateBookclub: openCreateBookclub,
                      ),
                  ],
                ),
              ),
            ),
          ),

          // Navbar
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

          // Header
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

  const BookclubpageEmptyState({
    super.key,
    required this.onCreateBookclub,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        const SizedBox(height: 75),

        const EmptyState(
          message: "You don’t have any\n bookclubs yet",
          imageURL:
              'assets/empty_states/No_books_empty_crop.png',
        ),

        const SizedBox(height: 75),

        PlusButton(
          label: "Create a new bookclub",
          onTap: onCreateBookclub,
        ),
      ],
    );
  }
}

class BookclubsListing extends StatelessWidget {
  final List<Map<String, dynamic>> bookclubs;
  final VoidCallback onCreateBookclub;

  const BookclubsListing({
    super.key,
    required this.bookclubs,
    required this.onCreateBookclub,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        const SizedBox(height: 20),

        ...bookclubs.map((bookclub) {
          final String bookclubId =
              bookclub['id'] as String;

          final String bookclubName =
              bookclub['name'] as String;

          final String? imageUrl =
              bookclub['image_url'] as String?;

          final String role =
              bookclub['role'] as String;

          /*
           * Only owners and admins get the edit pen.
           *
           * Members do not.
           */
          final bool canEdit =
              role == 'owner' || role == 'admin';

          return Padding(
            padding: const EdgeInsets.only(
              bottom: 10,
            ),
            child: BookclubCard(
              bookclubName: bookclubName,

              /*
               * If the club has an uploaded image,
               * pass the Supabase URL.
               *
               * Otherwise use the default asset.
               */
              bookclubImage:
                  imageUrl ??
                  'assets/default_bookclub.png',

              /*
               * Books aren't implemented yet,
               * so this is temporarily 0.
               */
              currentBookx: 0,

              /*
               * Owner/admin = pen.
               * Member = no pen.
               */
              isCreator: canEdit,

              onTap: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (context) =>
                        BookclubDetailsPage(
                          bookclubId: bookclubId,
                      // We'll use this ID when we
                      // connect the details page.
                      // bookclubId: bookclubId,
                    ),
                  ),
                );
              },
            ),
          );
        }),

        const SizedBox(height: 10),

        PlusButton(
          label: "Create a new bookclub",
          onTap: onCreateBookclub,
        ),
      ],
    );
  }
}