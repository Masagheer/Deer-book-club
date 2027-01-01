import 'dart:async';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:deer_bookclub_app/widgets/layout/screen_fit.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:deer_bookclub_app/services/share_passes.dart';
import 'package:deer_bookclub_app/services/bookclub_service.dart';
import 'package:deer_bookclub_app/services/safety_service.dart';
import 'package:deer_bookclub_app/widgets/popups/report_sheet.dart';
import 'package:deer_bookclub_app/services/local_storage_service.dart';
import 'package:deer_bookclub_app/services/network_guard.dart';
import 'package:deer_bookclub_app/services/open_profile.dart';
import 'package:deer_bookclub_app/screens/epub/epub_reader_page.dart';
import 'package:deer_bookclub_app/screens/epub/reader/copies/epub_check.dart';
import 'package:deer_bookclub_app/screens/epub/reader/copies/own_copies.dart';
import 'package:deer_bookclub_app/screens/epub/reader/copies/own_copy_page.dart';
import 'package:deer_bookclub_app/widgets/avatars/user_avatar.dart';

import 'book_source_page.dart';
import 'bookclub_settings_page.dart';
// import 'votes_page.dart';
// import 'past_books.dart';
import 'bookclubs_page.dart';

import '../../services/epub_service.dart';
import '../../widgets/books/pick_book_file.dart';
import 'package:deer_bookclub_app/models/book.dart';

import 'package:deer_bookclub_app/widgets/curved_navbar_controller.dart';
import 'package:deer_bookclub_app/controllers/library_edit_controller.dart';
import 'package:deer_bookclub_app/widgets/headers/go_back_header_tab.dart';
// import 'package:deer_bookclub_app/widgets/cards/announcement_card.dart';
// import 'package:deer_bookclub_app/widgets/cards/book_poll_carrd.dart';
import 'package:deer_bookclub_app/widgets/popups/bookclub_popup.dart';
// import 'package:deer_bookclub_app/widgets/buttons/Invite_link.dart';

import 'completion/book_completion_service.dart';
import 'completion/completion_prompts.dart';
import 'completion/past_book_page.dart';
import 'completion/past_books_section.dart';
import 'completion/add_past_book_page.dart';
import 'completion/past_books_cache.dart';
import 'package:deer_bookclub_app/services/streak_service.dart';

import 'package:deer_bookclub_app/services/social_links_service.dart';
import 'package:deer_bookclub_app/widgets/social/social_widgets.dart';
import 'package:deer_bookclub_app/widgets/year_end/year_end_card.dart';
import 'package:deer_bookclub_app/models/book_progress.dart';
import 'package:deer_bookclub_app/models/club_member.dart';
import 'package:deer_bookclub_app/services/bookclub_book_service.dart';
import 'package:deer_bookclub_app/widgets/club_page/audiobook_sheet.dart';
import 'package:deer_bookclub_app/widgets/club_page/club_book_editor.dart';
import 'package:deer_bookclub_app/widgets/settings/settings_form_page.dart'
    show showDiscardSheet;
import 'package:deer_bookclub_app/widgets/club_page/club_book_tab.dart';
import 'package:deer_bookclub_app/widgets/club_page/club_details_tab.dart';
import 'package:deer_bookclub_app/widgets/club_page/club_header.dart';
import 'package:deer_bookclub_app/widgets/club_page/club_members_tab.dart';
import 'package:deer_bookclub_app/widgets/club_page/club_section.dart';
import 'package:deer_bookclub_app/widgets/profile/profile_parts.dart';
import 'package:deer_bookclub_app/widgets/profile/profile_tiles.dart' show TabEmpty;
import 'package:share_plus/share_plus.dart';
import 'package:deer_bookclub_app/widgets/theme/app_colors.dart';

class BookclubDetailsPage extends StatefulWidget {
  final String bookclubId;

  const BookclubDetailsPage({
    super.key,
    required this.bookclubId,
  });

  @override
  State<BookclubDetailsPage> createState() => _BookclubDetailsState();
}

class _BookclubDetailsState extends State<BookclubDetailsPage>
    with SingleTickerProviderStateMixin {
  late final TabController _tabs = TabController(length: 3, vsync: this);
  int selectedIndex = 1;
  final EpubService _epubService = EpubService();

  // the current book's file, and whether I added a copy of my own
  BookAccess? _access;
  bool _hasOwnCopy = false;
  final LocalStorageService _localStorage = LocalStorageService();
  bool isUploadingBook = false;

  Book? currentBook;

  final LibraryEditController _editController =
      LibraryEditController();

  final supabase = Supabase.instance.client;

  Map<String, dynamic>? bookclub;

  String? ownerUsername;
  String? ownerAvatarUrl;
  int memberCount = 0;
  List<ClubMember> members = [];
  bool membersFailed = false;
  Map<String, BookProgress> progress = {}; // current book, by user id
  bool _editingBook = false; // the Current book tab is in edit mode
  bool _bookEdits = false; // with something that isn't saved yet
  bool isMember = false;
  bool membershipChecked = false;

  bool isLoading = true;
  bool canEdit = false;
  bool bookclubWasUpdated = false;

  bool rules_enabled = false;
  bool _showRulesOnOpen = false;

  bool get _hasRules =>
      rules_enabled && List.from(bookclub?['rules'] ?? []).isNotEmpty;

  // List<String> get _socialLinks =>
  //   List<String>.from(bookclub?['social_links'] ?? []);

  // join
  String? _joinStatus;
  bool _isRequestingJoin = false;
  bool _openToJoin = false; // people join without approval

  // completed books + live updates
  List<PastBook> pastBooks = [];
  RealtimeChannel? _clubChannel;
  Timer? _liveTimer;
  bool _liveBooks = false;
  bool _prompting = false;
  bool _pastCacheShown = false;
  int clubAcorns = 0;

  // social links
  List<SocialLink> socialLinks = [];
  bool _showSocialOnOpen = false;
  bool _welcomeRunning = false;

  @override
  void initState() {
    super.initState();

    fetchBookclub();
    loadCurrentBook();
    _loadPastBooks();
    _watchClub();
    _loadSocialLinks();
    StreakService.clubAcorns(widget.bookclubId).then((v) {
      if (mounted) setState(() => clubAcorns = v);
    });


    // WidgetsBinding.instance.addPostFrameCallback((_) {
    //   if (mounted) {
    //     showBookclubRulesPopup(context);
    //   }
    // });
  }

  // check if person is a member or not
  // count members
  // dont view some sections for non-members

  // Future<bool> areYouAMember() async{
  //   final user = supabase.auth.currentUser;

  //   if (user == null) {
  //     return false;
  //   }

  //   final membershipResponse = await supabase
  //     .from('bookclub_members')
  //     .select('role, rules_seen')
  //     .eq('bookclub_id', widget.bookclubId)
  //     .eq('user_id', user.id)
  //     .eq('status', 'active')
  //     .maybeSingle();

  //   final String? role = membershipResponse?['role'] as String?;
  //   final bool userCanEdit = role == 'owner' || role == 'admin';
  //   final bool userIsMember = role != null;

  //   _showRulesOnOpen = userIsMember &&
  //       role != 'owner' &&
  //       !((membershipResponse?['rules_seen'] as bool?) ?? true);

  //   // if (role == "owner" || role == "member"){
  //   //   setState(() {
  //   //     isMember = true;
  //   //   });
  //   // }else{
  //   //   isMember = false;
  //   // }

  //   return userIsMember;
  // }


  Future<void> deleteBookclub(String bookclubId) async {
    final online = await NetworkGuard.ensureOnline(context, message: 'You\'re not connected to the internet.');
    _liveTimer?.cancel();
    if (!online) {
      throw Exception('offline');
    }

    final response = await Supabase.instance.client.functions.invoke(
      'delete-bookclub',
      body: {
        'bookclubId': bookclubId,
      },
    );

    if (response.status != 200) {
      throw Exception(
        response.data?['error'] ?? 'Failed to delete bookclub',
      );
    }

    await _localStorage.deleteBookclub(bookclubId);
    await PastBooksCache.clear(widget.bookclubId); // error: undefined PastBooksCache

    if (!mounted) return;

    // Navigator.pop(context, true);
    // clear everything (spinner, this page) and land on the bookclubs page
    Navigator.of(context, rootNavigator: true).pushAndRemoveUntil(
      MaterialPageRoute(builder: (_) => BookclubPage()),
      (route) => route.isFirst,
    );
  }

  Future<void> leaveBookclub() async {
    final online = await NetworkGuard.ensureOnline(
      context,
      message: 'You\'re not connected to the internet.',
    );
    if (!online || !mounted) return;

    try {
      final response = await supabase.functions.invoke(
        'leave-bookclub',
        body: {'bookclubId': widget.bookclubId},
      );

      if (response.status != 200) {
        throw Exception(response.data?['error'] ?? 'Failed to leave bookclub');
      }

      // forget the local copy of this club
      await _localStorage.deleteBookclub(widget.bookclubId);
      await PastBooksCache.clear(widget.bookclubId); // error: undefined PastBooksCache

      if (!mounted) return;

      // go back to the page we came from; `true` tells it something changed
      Navigator.pop(context, true);
    } catch (error) {
      debugPrint('LEAVE BOOKCLUB ERROR: $error');
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Could not leave the bookclub.')),
      );
    }
  }

  // Future<void> requestToJoinBookclub(String bookclubId) async {
  //   final user = Supabase.instance.client.auth.currentUser;

  //   if (user == null) {
  //     throw Exception('You must be logged in.');
  //   }

  //   await Supabase.instance.client
  //       .from('bookclub_join_requests')
  //       .insert({
  //         'bookclub_id': bookclubId,
  //         'requester_id': user.id,
  //         'status': 'pending',
  //       });
  // }

  /// Owner, member count and my join status. Null when it can't be loaded.
  Future<Map<String, dynamic>?> _loadCard() async {
    try {
      final rows = await supabase
          .rpc('get_bookclub_card', params: {'p_id': widget.bookclubId}) as List;
      return rows.isEmpty ? null : Map<String, dynamic>.from(rows.first as Map);
    } catch (e) {
      debugPrint('BOOKCLUB CARD ERROR: $e');
      return null;
    }
  }

  void _showJoinStatus(Map<String, dynamic>? card) {
    // this screen only runs for non-members, so a stale
    // approved/denied row must not hide the button
    final pending = card?['request_status'] == 'pending';
    if (!mounted) return;
    setState(() {
      _joinStatus = pending ? 'pending' : null;
      _openToJoin = card?['approval_required'] == false;
    });
  }

  // Future<void> _loadJoinStatus() async {
  //   final status = await getJoinRequestStatus(widget.bookclubId);
  //   if (!mounted) return;
  //   setState(() => _joinStatus = status);
  // }

  // Future<void> _loadJoinStatus() async {
  //   final user = Supabase.instance.client.auth.currentUser;

  //   if (user == null) {
  //     return;
  //   }

  //   final membership = await Supabase.instance.client
  //       .from('bookclub_members')
  //       .select('user_id')
  //       .eq('bookclub_id', widget.bookclubId)
  //       .eq('user_id', user.id)
  //       .maybeSingle();

  //   if (membership != null) {
  //     setState(() {
  //       _joinStatus = 'approved';
  //     });

  //     return;
  //   }

  //   final request = await Supabase.instance.client
  //       .from('bookclub_join_requests')
  //       .select('status')
  //       .eq('bookclub_id', widget.bookclubId)
  //       .eq('requester_id', user.id)
  //       .maybeSingle();

  //   if (!mounted) return;

  //   setState(() {
  //     _joinStatus = request?['status'] as String?;
  //   });
  // }

  Future<void> _requestToJoin() async {
    if (_isRequestingJoin) return;

    setState(() {
      _isRequestingJoin = true;
    });

    try {
      final result = await BookclubService.join(widget.bookclubId);

      if (!mounted) return;
      if (result == 'not_found') throw Exception('bookclub is gone');
      if (result != 'pending') {
        // we're in: reopen the page as a member
        Navigator.pushReplacement(
          context,
          MaterialPageRoute(
            builder: (_) => BookclubDetailsPage(bookclubId: widget.bookclubId),
          ),
        );
        return;
      }

      setState(() {
        _joinStatus = 'pending';
      });

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Join request sent.'),
        ),
      );
    } catch (e) {
      debugPrint('JOIN REQUEST ERROR: $e');

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Could not join. Please try again.'),
        ),
      );
    } finally {
      if (mounted) {
        setState(() {
          _isRequestingJoin = false;
        });
      }
    }
  }

  Future<void> _openPastBook(PastBook b) async {
    await Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => PastBookPage(past: b, canManage: canEdit)),
    );
    if (mounted) _loadPastBooks();
  }

  Future<void> _addPastBook() async {
    final added = await Navigator.push<bool>(
      context,
      MaterialPageRoute(
        builder: (_) => AddPastBookPage(bookclubId: widget.bookclubId),
      ),
    );
    if (added == true && mounted) _loadPastBooks();
  }

  @override
  void dispose() {
    _tabs.dispose();
    _editController.dispose();
    _liveTimer?.cancel();
    if (_clubChannel != null) supabase.removeChannel(_clubChannel!);
    super.dispose();
  }

  Future<void> _loadSocialLinks() async {
    final cached = await SocialLinksService.cached(widget.bookclubId);
    if (mounted && cached.isNotEmpty && socialLinks.isEmpty) {
      setState(() => socialLinks = cached);
    }
    try {
      final fresh = await SocialLinksService.load(widget.bookclubId);
      if (!mounted) return;
      setState(() => socialLinks = fresh);
    } catch (e) {
      debugPrint('SOCIAL LINKS ERROR: $e'); // offline: the saved list stays
    }
  }

  /// Rules popup first (if there are rules), then the social media popup.
  Future<void> _runWelcomePopups({required bool rules, required bool social}) async {
    if (_welcomeRunning || (!rules && !social)) return;
    _welcomeRunning = true;
    try {
      await WidgetsBinding.instance.endOfFrame;
      if (!mounted || bookclub == null) return;

      if (rules && _hasRules) {
        try {
          await supabase.rpc('mark_rules_seen',
              params: {'p_bookclub_id': widget.bookclubId});
        } catch (e) {
          debugPrint('MARK RULES SEEN ERROR: $e');
        }
        if (!mounted) return;
        await showBookclubRulesPopup(context); // waits until it is closed
      }

      if (!mounted || !social) return;
      await _loadSocialLinks();
      if (!mounted || socialLinks.isEmpty) return; // nothing to show yet

      try {
        await supabase.rpc('mark_social_seen',
            params: {'p_bookclub_id': widget.bookclubId});
      } catch (e) {
        debugPrint('MARK SOCIAL SEEN ERROR: $e');
      }
      if (!mounted) return;
      await showSocialJoinPopup(
        context,
        bookclubName: bookclub!['name'] as String,
        links: socialLinks,
      );
    } finally {
      _welcomeRunning = false;
    }
  }

  // ================================================================
  // COMPLETED BOOKS + LIVE UPDATES
  // ================================================================

    Future<void> _loadPastBooks() async {
      // 1) the saved shelf, instantly
      if (!_pastCacheShown) {
        _pastCacheShown = true;
        final cached = await PastBooksCache.load(widget.bookclubId); // error: undefined PastBooksCache
        if (mounted && cached.isNotEmpty && pastBooks.isEmpty) {
          setState(() => pastBooks = cached);
        }
      }

      // 2) the real list, then save it
      try {
        final fresh = await BookCompletionService.loadPastBooks(widget.bookclubId);
        if (!mounted) return;
        // if (pastBooks.isEmpty) setState(() => pastBooks = fresh);

        final withCovers = await PastBooksCache.sync(widget.bookclubId, fresh); // error: undefined PastBooksCache
        if (!mounted) return;
        setState(() => pastBooks = withCovers);
        _runPrompts(); // only on fresh data, never on the cache
      } catch (e) {
        debugPrint('PAST BOOKS ERROR: $e'); // offline: the saved shelf stays
      }
    }

  Future<void> _runPrompts() async {
    if (_prompting || pastBooks.isEmpty) return;
    _prompting = true;
    try {
      // wait until we know whether you're a member
      for (int i = 0; i < 20 && mounted && !membershipChecked; i++) {
        await Future.delayed(const Duration(milliseconds: 500));
      }
      if (!mounted || !isMember) return;
      await CompletionPrompts.run(
        context: context,
        books: pastBooks,
        stillMounted: () => mounted,
      );
    } finally {
      _prompting = false;
    }
  }

  // Future<void> _openPastBook(PastBook b) async {
  //   await Navigator.push(
  //     context,
  //     MaterialPageRoute(builder: (_) => PastBookPage(past: b)),
  //   );
  //   if (mounted) _loadPastBooks();
  // }

  void _watchClub() {
    PostgresChangeFilter filter() => PostgresChangeFilter(
          type: PostgresChangeFilterType.eq,
          column: 'bookclub_id',
          value: widget.bookclubId,
        );

    _clubChannel = supabase
        .channel('club-${widget.bookclubId}')
        .onPostgresChanges(
          event: PostgresChangeEvent.all,
          schema: 'public',
          table: 'bookclub_members',
          filter: filter(),
          callback: (_) => _scheduleLive(books: false),
        )
        .onPostgresChanges(
          event: PostgresChangeEvent.all,
          schema: 'public',
          table: 'bookclub_books',
          filter: filter(),
          callback: (_) => _scheduleLive(books: true),
        )
        .subscribe();
  }

  void _scheduleLive({required bool books}) {
    if (books) _liveBooks = true;
    _liveTimer?.cancel();
    _liveTimer = Timer(const Duration(milliseconds: 600), () {
      if (!mounted) return;
      final reloadBooks = _liveBooks;
      _liveBooks = false;
      _refreshMembers();
      if (reloadBooks) {
        loadCurrentBook(); // a finished book leaves "Current Book"
        _loadPastBooks(); // and lands on the Past Books shelf
      }
    });
  }

  Future<void> _refreshMembers() async {
    final user = supabase.auth.currentUser;
    if (user == null) return;
    if (membersFailed) setState(() => membersFailed = false);
    try {
      final rows = List<Map<String, dynamic>>.from(await supabase
          .from('bookclub_members')
          .select('user_id, role, joined_at')
          .eq('bookclub_id', widget.bookclubId)
          .eq('status', 'active'));
      final mine = rows.where((r) => r['user_id'] == user.id).toList();
      if (!mounted) return;
      setState(() {
        memberCount = rows.length;
        if (mine.isEmpty) {
          isMember = false;
          canEdit = false;
        } else {
          isMember = true;
          canEdit = mine.first['role'] == 'owner' || mine.first['role'] == 'admin';
        }
      });
      await _showMembers(rows);
    } catch (e) {
      debugPrint('REFRESH MEMBERS ERROR: $e');
      if (mounted) setState(() => membersFailed = true);
    }
  }

  /// Adds names and pictures to the member rows and lists them.
  Future<void> _showMembers(List<Map<String, dynamic>> rows) async {
    try {
      final profiles = await supabase.rpc('get_profiles_basic', params: {
        'p_ids': [for (final r in rows) r['user_id']],
      }) as List;
      if (!mounted) return;
      setState(() {
        members = ClubMember.fromRows(rows, profiles);
        membersFailed = false;
      });
    } catch (e) {
      debugPrint('MEMBER NAMES ERROR: $e');
      if (mounted) setState(() => membersFailed = true);
    }
  }

  /// Where everyone is in the current book (no row: they never opened it).
  Future<void> _loadAccess(String bookId) async {
    try {
      final own = await OwnCopies.find(bookId) != null;
      final access = await BookAccess.of(bookId);
      if (!mounted || currentBook?.id != bookId) return;
      setState(() {
        _hasOwnCopy = own;
        _access = access;
      });
    } catch (e) {
      debugPrint('BOOK ACCESS ERROR: $e'); // offline: keep what's there
    }
  }

  Future<void> _openOwnCopy(Book book) async {
    final read = await Navigator.push<bool>(
      context,
      MaterialPageRoute(builder: (_) => OwnCopyPage(book: book)),
    );
    if (!mounted) return;
    _loadAccess(book.id!);
    if (read == true) await _read(book);
  }

  Future<void> _loadProgress(String? bookId) async {
    if (bookId == null) return;
    try {
      final rows = await supabase
          .from('bookclub_book_progress')
          .select('user_id, progress, finished_at, dnf_at')
          .eq('bookclub_book_id', bookId);
      if (!mounted) return;
      setState(() => progress = {
            for (final r in rows)
              r['user_id'] as String: BookProgress.fromRow(r),
          });
    } catch (e) {
      debugPrint('PROGRESS ERROR: $e'); // offline: keep what's there
    }
  }

  Future<void> fetchBookclub() async {
    try {
      final user = supabase.auth.currentUser;

      if (user == null) {
        if (!mounted) return;

        setState(() {
          isLoading = false;
        });

        return;
      }

      final localBookclub = await _localStorage.loadBookclub(widget.bookclubId);
      final localOwner = await _localStorage.loadOwner(widget.bookclubId);
      final localBookclubImage = await _localStorage.getBookclubImagePath(widget.bookclubId);
      final localOwnerAvatar = await _localStorage.getOwnerAvatarPath(widget.bookclubId);

      if (localBookclub != null) {
        final cachedBookclub = Map<String, dynamic>.from(localBookclub);

        if (localBookclubImage != null) {
          cachedBookclub['image_url'] = localBookclubImage;
        }

        if (!mounted) return;

        setState(() {
          bookclub = cachedBookclub;
          ownerUsername = localOwner?['username'] as String?;
          ownerAvatarUrl = localOwnerAvatar ?? (localOwner?['avatar_url'] as String?);
          memberCount = (localBookclub['member_count'] as int?) ?? memberCount;
          canEdit = (localBookclub['can_edit'] as bool?) ?? false;
          rules_enabled = localBookclub['rules_enabled'] as bool? ?? false;
          isLoading = false;
          isMember = true;            // <- new
          membershipChecked = true;   // <- new
        });
      }

      // the club, its members and its card (owner + join status), all at once
      final (clubResponse, memberRows, card) = await (
        supabase
            .from('bookclubs')
            .select('id, name, bio, image_url, owner_id, created_at, rules_enabled, rules, is_private, approval_required, interests, language, country')
            .eq('id', widget.bookclubId)
            .maybeSingle()
            .then((row) => row),
        // only members may read this list, so it is empty for everyone else
        supabase
            .from('bookclub_members')
            .select('user_id, role, joined_at, rules_seen, social_seen')
            .eq('bookclub_id', widget.bookclubId)
            .eq('status', 'active')
            .then(List<Map<String, dynamic>>.from),
        _loadCard(),
      ).wait;

      if (clubResponse == null) {
        debugPrint('Bookclub not found.');
        await _localStorage.deleteBookclub(widget.bookclubId);
        await PastBooksCache.clear(widget.bookclubId); // error: undefined PastBooksCache

        if (!mounted) return;

        setState(() {
          bookclub = null;
          isLoading = false;
        });

        return;
      }

      final freshBookclub = Map<String, dynamic>.from(clubResponse);

      final mine = memberRows.where((m) => m['user_id'] == user.id);
      final membershipResponse = mine.isEmpty ? null : mine.first;

      final String? role = membershipResponse?['role'] as String?;
      final bool userCanEdit = role == 'owner' || role == 'admin';
      final bool userIsMember = role != null;

      _showRulesOnOpen = userIsMember &&
          role != 'owner' &&
          ((membershipResponse?['rules_seen'] as bool?) == false);

      _showSocialOnOpen = userIsMember &&
        role != 'owner' &&
        ((membershipResponse?['social_seen'] as bool?) == false);

      debugPrint('MEMBERSHIP ROLE: $role, rules_seen: ${membershipResponse?['rules_seen']}');

      if (mounted) {
        setState(() {
          isMember = userIsMember;
          membershipChecked = true;
          canEdit = userCanEdit;
        });
      }
      if (userIsMember) _showMembers(memberRows);

      final int totalMembers = userIsMember
          ? memberRows.length
          : (card?['member_count'] as int?) ?? 0;

      final savedAvatar = localOwner?['avatar_url'] as String?;
      final refreshedOwner = {
        'username': card?['owner_username'] as String? ??
            localOwner?['username'] as String? ??
            'Unknown',
        'avatar_url':
            card == null ? savedAvatar : card['owner_avatar_url'] as String?,
      };

      // show the fresh owner immediately (remote URL, your card already handles http)
      if (mounted) {
        setState(() {
          ownerUsername = refreshedOwner['username'];
          ownerAvatarUrl = refreshedOwner['avatar_url'];
        });
      }
      
      if (!userIsMember) {
        if (!mounted) return;
        setState(() {
          bookclub = freshBookclub;
          ownerUsername = refreshedOwner['username'];
          ownerAvatarUrl = refreshedOwner['avatar_url'];
          memberCount = totalMembers;
          canEdit = false;
          isMember = false;
          isLoading = false;
        });
        await _localStorage.deleteBookclub(widget.bookclubId);
        await PastBooksCache.clear(widget.bookclubId); // error: undefined PastBooksCache
        _showJoinStatus(card);
        return;
      }

      final refreshedBookclub = Map<String, dynamic>.from(freshBookclub)
        ..['member_count'] = totalMembers
        ..['can_edit'] = userCanEdit;

      await _localStorage.saveBookclub(widget.bookclubId, refreshedBookclub);
      await _localStorage.saveOwner(widget.bookclubId, refreshedOwner);

      final remoteImageUrl = refreshedBookclub['image_url'] as String?;
      if (remoteImageUrl != null && remoteImageUrl.isNotEmpty) {
        final localImagePath = await _localStorage.saveRemoteImageToFile(
          '${(await _localStorage.getBookclubDirectory(widget.bookclubId)).path}/bookclub_image.jpg',
          remoteImageUrl,
        );

        if (localImagePath != null) {
          refreshedBookclub['image_url'] = localImagePath;
          await _localStorage.saveBookclub(widget.bookclubId, refreshedBookclub);
        }
      }

      final ownerAvatarUrlValue = refreshedOwner['avatar_url'] as String?;
      if (ownerAvatarUrlValue != null && AvatarRef.isCustom(ownerAvatarUrlValue)) {
        final localOwnerAvatarPath = await _localStorage.saveRemoteImageToFile(
          '${(await _localStorage.getBookclubDirectory(widget.bookclubId)).path}/owner_avatar.jpg',
          ownerAvatarUrlValue,
        );

        if (localOwnerAvatarPath != null) {
          refreshedOwner['avatar_url'] = localOwnerAvatarPath;
          await _localStorage.saveOwner(widget.bookclubId, refreshedOwner);
        }
      }

      if (!mounted) return;

      setState(() {
        bookclub = refreshedBookclub;
        ownerUsername = refreshedOwner['username'] as String?;
        ownerAvatarUrl = refreshedOwner['avatar_url'] as String?;
        memberCount = totalMembers;
        canEdit = userCanEdit;
        isLoading = false;
        isMember = true;
        rules_enabled = bookclub!['rules_enabled'] as bool? ?? false;
      });

      if (_showRulesOnOpen || _showSocialOnOpen) {
        final rules = _showRulesOnOpen;
        final social = _showSocialOnOpen;
        _showRulesOnOpen = false;
        _showSocialOnOpen = false;
        _runWelcomePopups(rules: rules, social: social);
      }
   
    } on PostgrestException catch (error) {
      debugPrint('Failed to fetch bookclub: ${error.message}');

      if (!mounted) return;

      setState(() {
        isLoading = false;
        membersFailed = true;
      });
    } catch (error) {
      debugPrint('Failed to fetch bookclub: $error');

      if (!mounted) return;

      setState(() {
        isLoading = false;
        membersFailed = true;
      });
    }
    
    // if (_showRulesOnOpen) {
    //   _showRulesOnOpen = false;
    //   WidgetsBinding.instance.addPostFrameCallback((_) async {
    //     if (!mounted || bookclub == null || !_hasRules) return;
    //     showBookclubRulesPopup(context);
    //     try {
    //       await supabase.rpc('mark_rules_seen',
    //           params: {'p_bookclub_id': widget.bookclubId});
    //     } catch (e) {
    //       debugPrint('MARK RULES SEEN ERROR: $e');
    //     }
    //   });
    // }

    // WidgetsBinding.instance.addPostFrameCallback((_) {
    //   if (mounted && bookclub != null && rules_enabled == true) {
    //     showBookclubRulesPopup(context);
    //   }
    // });
  }

  // upload book to 

  Future<void> loadCurrentBook() async {
    final cachedBook = await _localStorage.loadCurrentBook(widget.bookclubId);
    if (cachedBook != null) {
      final cachedCurrentBook = Book.fromJson(cachedBook);
      if (!mounted) return;
      setState(() {
        currentBook = cachedCurrentBook;
      });
    }

    try {
      final data = await Supabase.instance.client
          .from('bookclub_books')
          .select()
          .eq('bookclub_id', widget.bookclubId)
          .eq('status', 'reading')
          .order('created_at', ascending: false)
          .limit(1)
          .maybeSingle();

      if (!mounted) return;

      if (data == null) {
        await _localStorage.deleteCurrentBook(widget.bookclubId);
        setState(() {
          currentBook = null;
          _editingBook = false; // someone else closed or removed it
        });
        return;
      }

      debugPrint('📚 CURRENT BOOK LOADED: $data');
      _loadProgress(data['id'] as String);

      final book = Book(
        path: '',
        title: data['title'] as String,
        author: data['author'] as String,
        coverPath: null,
        id: data['id'] as String,
        bookclubId: data['bookclub_id'] as String,
        coverUrl: data['cover_url'] as String?,
        epubPath: (data['epub_path'] as String?) ?? '',
        // epubPath: data['epub_path'] as String,
        chapterCount: data['chapter_count'] as int?,
        pageCount: data['page_count'] as int?,
        startedAt: data['created_at'] as String?,
        audiobookUrl: data['audiobook_url'] as String?,
      );

      String? localCoverPath;
      final coverUrl = book.coverUrl;
      if (coverUrl != null && coverUrl.isNotEmpty) {
        final localBookDirectory = await _localStorage.getBookclubDirectory(widget.bookclubId);
        final localCoverFile = '${localBookDirectory.path}/current_book/cover.jpg';
        localCoverPath = await _localStorage.saveRemoteImageToFile(
          localCoverFile,
          coverUrl,
        );
      }

      final currentBookToSave = Book(
        path: book.path,
        title: book.title,
        author: book.author,
        coverPath: localCoverPath ?? book.coverPath,
        id: book.id,
        bookclubId: book.bookclubId,
        coverUrl: book.coverUrl,
        epubPath: book.epubPath,
        chapterCount: book.chapterCount,
        pageCount: book.pageCount,
        startedAt: book.startedAt,
        audiobookUrl: book.audiobookUrl,
      );

      await _localStorage.saveCurrentBook(
        widget.bookclubId,
        currentBookToSave.toJson(),
      );

      setState(() {
        if (currentBook?.id != currentBookToSave.id) _access = null;
        currentBook = currentBookToSave;
      });
      _loadAccess(currentBookToSave.id!);
    } catch (e) {
      debugPrint('❌ FAILED TO LOAD CURRENT BOOK: $e');
    }
  }

  // ================================================================
  // DELETE BOOKCLUB POPUP
  // ================================================================

    void showDeleteBookclubPopup(BuildContext context) {
      final String imageUrl = (bookclub!['image_url'] as String?) ?? '';
      final pageContext = this.context; // the page, not the popup
      bool deleting = false;

      showModalBottomSheet(
        context: context,
        backgroundColor: Colors.transparent,
        isScrollControlled: true,
        builder: (sheetContext) {
          return BookclubLeavePopup(
            imageUrl: imageUrl,
            question: "Are you sure you wanna delete this bookclub?",
            firstButtonText: "Delete Bookclub",
            secondButtonText: "Cancel",
            firstButtonOnPressed: () async {
              if (deleting) return;
              deleting = true;

              // close the popup, then block the screen with a spinner
              Navigator.pop(sheetContext);
              showDialog(
                context: pageContext,
                barrierDismissible: false,
                builder: (_) => const PopScope(
                  canPop: false,
                  child: Center(child: CircularProgressIndicator()),
                ),
              );

              try {
                await deleteBookclub(widget.bookclubId);
              } catch (error) {
                debugPrint('failed to delete bookclub because of $error');
                if (pageContext.mounted) {
                  Navigator.of(pageContext, rootNavigator: true).pop(); // spinner
                  ScaffoldMessenger.of(pageContext).showSnackBar(
                    const SnackBar(content: Text('Could not delete the bookclub.')),
                  );
                }
              }
            },
            secondButtonOnPressed: () => Navigator.pop(sheetContext),
          );
        },
      );
    }

  // void showDeleteBookclubPopup(BuildContext context) {
  //   final String imageUrl = bookclub!['image_url'];
  //   showModalBottomSheet(
  //     context: context,
  //     backgroundColor: Colors.transparent,
  //     isScrollControlled: true,
  //     builder: (context) {
  //       return BookclubLeavePopup(
  //         imageUrl: imageUrl,
  //         question:
  //             "Are you sure you wanna delete this bookclub?",
  //         firstButtonText: "Delete Bookclub",
  //         secondButtonText: "Cancel",
  //         firstButtonOnPressed: () async {
  //           try{
  //             await deleteBookclub(widget.bookclubId);
  //             Navigator.push(context, MaterialPageRoute(builder: ((context) => BookclubPage())));
  //           } catch (error){
  //             debugPrint('failed to delete bookclub because of ${error}');
  //           }
  //         },
  //         secondButtonOnPressed: () {
  //           Navigator.pop(context);
  //         },
  //       );
  //     },
  //   );
  // }

  // ================================================================
  // RULES POPUP
  // ================================================================

  Future<void> showBookclubRulesPopup(BuildContext context) {
    final String imageUrl = (bookclub!['image_url'] as String?) ?? '';
    return showModalBottomSheet<void>(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (context) {
        return BookclubRulesPopup(
          imageUrl: imageUrl,
          rules: List<String>.from(bookclub!['rules'] ?? []),
        );
      },
    );
  }

  // ================================================================
  // LEAVE BOOKCLUB POPUP
  // ================================================================

  void showBookclubPopup(BuildContext context) {
    final String imageUrl = (bookclub!['image_url'] as String?) ?? '';
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (sheetContext) {
        return BookclubLeavePopup(
          question: "Are you sure you wanna leave this bookclub?",
          firstButtonText: "Leave Bookclub",
          secondButtonText: "Stay in Bookclub",
          firstButtonOnPressed: () async {
            Navigator.pop(sheetContext); // close the popup
            await leaveBookclub();       // leave, then go back
          },
          secondButtonOnPressed: () {
            Navigator.pop(sheetContext);
          },
          imageUrl: imageUrl,
        );
      },
    );
  }

  Future<void> selectBook() async {
    if (!canEdit) return;
    try {
      final pickedPath = await pickBookFile(context);

      if (pickedPath == null) {
        return;
      }

      if (!mounted) return;

      final ownCopies = (await OwnCopiesSetting.load()).on;
      if (!mounted) return;
      BookSource? source;
      if (ownCopies) {
        final pass = await SharePass.mine();
        if (!mounted) return;
        source = await Navigator.push<BookSource>(
          context,
          MaterialPageRoute(
              builder: (_) => BookSourcePage(shared: pass.works, pass: pass)),
        );
        if (source == null || !mounted) return;
      }

      setState(() {
        isUploadingBook = true;
      });

      final book = await _epubService.uploadBookToBookclub(
        bookclubId: widget.bookclubId,
        epubPath: pickedPath,
        copyUrl: source?.link,
        shared: source?.isShared ?? false,
        withPass: source?.pass ?? false,
      );

      if (!mounted) return;

      setState(() {
        currentBook = book;
        progress = {};
        _access = null;
        _hasOwnCopy = false;
        isUploadingBook = false;
      });
      _loadAccess(book.id!);
    } catch (e) {
      debugPrint('Failed to upload book: $e');

      if (!mounted) return;

      setState(() {
        isUploadingBook = false;
      });

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
              e is EpubProblem
                  ? e.message
                  : SharePass.isMissing(e)
                      ? SharePass.missingNote
                      : 'Failed to upload book.'),
        ),
      );
    }
  }

  // ================================================================
  // PAGE
  // ================================================================

  static const _tabItems = [
    (icon: Icons.info_outline_rounded, size: 25.0, name: 'Bookclub details'),
    (icon: Icons.auto_stories_rounded, size: 24.0, name: 'Current book'),
    (icon: Icons.groups_rounded, size: 27.0, name: 'Members'),
  ];

  // keeps the last row above the navbar
  static const _bottomInset = 150.0;

  String? get _myId => supabase.auth.currentUser?.id;

  Future<bool> _online() async {
    final online = await NetworkGuard.ensureOnline(
      context,
      message: 'You\'re not connected to the internet.',
    );
    return online && mounted;
  }

  Future<void> _refreshAll() => Future.wait([
        fetchBookclub(),
        loadCurrentBook(),
        _loadPastBooks(),
        _loadSocialLinks(),
      ]);

  Future<void> _share(BuildContext button) async {
    final box = button.findRenderObject() as RenderBox?;
    await Share.share(
      bookclubShareText(bookclub!['name'] as String, widget.bookclubId),
      // iPads need to know where the popover points
      sharePositionOrigin:
          box == null ? null : box.localToGlobal(Offset.zero) & box.size,
    );
  }

  Future<void> _openSettings() async {
    if (!await _online()) return;

    // settings save one page at a time, so this can
    // be true however the user comes back
    var changed = false;
    await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => BookclubSettingsPage(
          bookclubId: widget.bookclubId,
          onChanged: () => changed = true,
        ),
      ),
    );
    if (!mounted || !changed) return;

    _loadSocialLinks();
    _loadPastBooks();
    await fetchBookclub();
    // Remember that something changed so
    // BookclubPage can refresh when we go back.
    if (mounted) setState(() => bookclubWasUpdated = true);
  }

  Future<void> _manageLinks() async {
    await showSocialSheet(
      context,
      bookclubId: widget.bookclubId,
      bookclubName: bookclub!['name'] as String,
      initial: socialLinks,
      canManage: canEdit,
      onChanged: (links) {
        if (mounted) setState(() => socialLinks = links);
      },
    );
    if (mounted) _loadSocialLinks();
  }

  Future<void> _manageMembers() async {
    await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => ManageMembersPage(bookclubId: widget.bookclubId),
      ),
    );
    if (mounted) _refreshMembers();
  }

  // ───────────────────────── current book ─────────────────────────

  Future<void> _read(Book book) async {
    await Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => EpubReaderPage(book: book)),
    );
    // coming back from the reader: refresh everyone's progress bars
    if (!mounted) return;
    _loadProgress(book.id);
    _loadAccess(book.id!);
  }

  bool get _editing => _editingBook && canEdit && currentBook != null;

  void _setEditing(bool on) {
    if (on) HapticFeedback.mediumImpact();
    setState(() {
      _editingBook = on;
      _bookEdits = false;
    });
  }

  /// Leaves edit mode, asking first when something isn't saved.
  Future<void> _closeEditor() async {
    FocusScope.of(context).unfocus();
    if (_bookEdits && await showDiscardSheet(context) != true) return;
    if (mounted) _setEditing(false);
  }

  /// The back button leaves edit mode first, then the page.
  void _back() {
    final nothingToLose = _tabs.index != 1 && !_bookEdits;
    if (_editing && !nothingToLose) {
      _closeEditor();
    } else {
      Navigator.pop(context, bookclubWasUpdated);
    }
  }

  /// Own copies or the club's file, and the link. Saved at once.
  Future<void> _changeSource(Book book, BookAccess access) async {
    final pass = await SharePass.mine();
    if (!mounted) return;
    final source = await Navigator.push<BookSource>(
      context,
      MaterialPageRoute(
        builder: (_) => BookSourcePage(
          shared: access.shared,
          link: access.link ?? '',
          buttonLabel: 'Save',
          pass: pass,
        ),
      ),
    );
    if (source == null || !mounted || !await _online()) return;
    try {
      await BookclubBookService().setSource(book.id!, source.link, withPass: source.pass);
      await _loadAccess(book.id!);
      if (!mounted) return;
      ScaffoldMessenger.of(context)
          .showSnackBar(const SnackBar(content: Text('Saved.')));
    } catch (e) {
      debugPrint('BOOK SOURCE ERROR: $e');
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
          content: Text(SharePass.isMissing(e)
              ? SharePass.missingNote
              : 'Couldn\'t save that. Please try again.')));
    }
  }

  /// The website with the audiobook. Saved at once, apart from the title.
  Future<void> _changeAudiobook(Book book) async {
    final saved = await showAudiobookSheet(
      context,
      book: book,
      onSave: (url) async {
        try {
          await BookclubBookService().setAudiobook(book.id!, url);
          return true;
        } catch (e) {
          debugPrint('AUDIOBOOK LINK ERROR: $e');
          return false;
        }
      },
    );
    if (!saved) return;
    await loadCurrentBook();
    if (!mounted) return;
    ScaffoldMessenger.of(context)
        .showSnackBar(const SnackBar(content: Text('Saved.')));
  }

  Future<bool> _saveBook(Book book, String title, File? cover) async {
    if (!await _online()) return false;
    try {
      await BookclubBookService()
          .updateBook(book: book, title: title, cover: cover);
      await loadCurrentBook();
      if (!mounted) return true;
      bookclubWasUpdated = true;
      _setEditing(false);
      ScaffoldMessenger.of(context)
          .showSnackBar(const SnackBar(content: Text('Saved.')));
      return true;
    } catch (e) {
      debugPrint('SAVE BOOK ERROR: $e');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
            content: Text('Couldn\'t save that. Please try again.')));
      }
      return false;
    }
  }

  /// Asks first, then changes the book and shows where that leaves the club.
  Future<void> _changeBook({
    required String title,
    required String text,
    required String yes,
    required String error,
    required Future<void> Function() change,
  }) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(title),
        content: Text(text),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: Text(yes, style: TextStyle(color: context.colors.accent)),
          ),
        ],
      ),
    );
    if (ok != true || !mounted || !await _online()) return;
    try {
      await change();
      if (!mounted) return;
      _setEditing(false);
      // if that closed the book, it moves to the Past books shelf
      await Future.wait([loadCurrentBook(), _loadPastBooks()]);
    } catch (e) {
      debugPrint('CHANGE BOOK ERROR: $e');
      if (!mounted) return;
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(error)));
    }
  }

  void _dnf(Book book) => _changeBook(
        title: 'Stop reading this book?',
        text:
            'You will be counted as "did not finish". If you read further later, this is cancelled. If everyone else is done, this closes the book.',
        yes: 'DNF',
        error: 'Could not update.',
        change: () => BookCompletionService.markDnf(book.id!),
      );

  void _finishBook(Book book) => _changeBook(
        title: 'Finish this book for everyone?',
        text:
            'Readers who have not finished are counted as unfinished. This cannot be undone.',
        yes: 'Finish',
        error: 'Could not finish the book.',
        change: () => BookCompletionService.forceComplete(book.id!),
      );

  void _dropBook(Book book) => _changeBook(
        title: 'Drop this book for everyone?',
        text:
            'The reading stops for the whole bookclub. The book goes to Past books marked DNF and isn\'t counted as read. This cannot be undone.',
        yes: 'Drop it',
        error: 'Could not drop the book.',
        change: () => BookCompletionService.dropBook(book.id!),
      );

  void _removeBook(Book book) => _changeBook(
        title: 'Remove this book?',
        text:
            'The book is deleted for everyone, with all the reading progress and comments. It won\'t be in Past books. This cannot be undone.',
        yes: 'Remove',
        error: 'Could not remove the book.',
        change: () async {
          await BookclubBookService().deleteBookclubBook(bookId: book.id!);
          await _localStorage.deleteCurrentBook(widget.bookclubId);
        },
      );

  // ───────────────────────── tabs ─────────────────────────

  /// What someone who hasn't joined sees in a members-only tab.
  Widget _locked(String key, String text) => ProfileTabScroll(
        key: PageStorageKey(key),
        bottomInset: _bottomInset,
        slivers: [
          SliverToBoxAdapter(
            child: TabEmpty(icon: Icons.lock_outline_rounded, text: text),
          ),
        ],
      );

  Widget _detailsTab() {
    const side = EdgeInsets.symmetric(horizontal: kClubSide);
    return ProfileTabScroll(
      key: const PageStorageKey('club-details'),
      bottomInset: _bottomInset,
      slivers: [
        SliverList.list(
          children: [
            const SizedBox(height: 22),
            if (isMember) ...[
              YearEndCards(
                clubId: widget.bookclubId,
                padding: side.copyWith(bottom: 30),
              ),
              ClubLinksSection(
                links: socialLinks,
                onManage: canEdit ? _manageLinks : null,
              ),
              if (pastBooks.isNotEmpty || canEdit)
                PastBooksSection(
                  books: pastBooks,
                  onOpen: _openPastBook,
                  onAdd: canEdit ? _addPastBook : null,
                ),
            ],
            if (_hasRules)
              ClubRulesSection(
                rules: List<String>.from(bookclub!['rules'] as List),
                onSeeAll: () => showBookclubRulesPopup(context),
              ),
            ClubAboutSection(club: bookclub!),
            if (membershipChecked && !canEdit)
              QuietAction(
                text: 'Is something in this bookclub not okay?',
                link: 'Report Bookclub',
                onTap: () => showReportSheet(
                  context,
                  kind: ReportKind.bookclub,
                  id: widget.bookclubId,
                ),
              ),
            if (isMember)
              canEdit
                  ? QuietAction(
                      text:
                          'Deleting the bookclub deletes everything in it: the books, the reading progress and the discussions.',
                      link: 'Delete Bookclub',
                      onTap: () async {
                        if (await _online()) showDeleteBookclubPopup(context);
                      },
                    )
                  : QuietAction(
                      text:
                          'Leaving removes the bookclub from your app, with its books, your progress and the discussions.',
                      link: 'Leave Bookclub',
                      onTap: () async {
                        if (await _online()) showBookclubPopup(context);
                      },
                    ),
          ],
        ),
      ],
    );
  }

  Widget _bookTab() {
    if (!isMember) {
      return _locked('club-book', 'Join to see what this bookclub is reading.');
    }
    final book = currentBook;
    if (book == null || isUploadingBook) {
      return ProfileTabScroll(
        key: const PageStorageKey('club-book'),
        bottomInset: _bottomInset,
        slivers: [
          SliverToBoxAdapter(
            child: NoCurrentBook(
              uploading: isUploadingBook,
              last: pastBooks.where((b) => b.source == 'app').firstOrNull,
              onUpload: canEdit ? selectBook : null,
            ),
          ),
        ],
      );
    }

    if (_editing) {
      return ProfileTabScroll(
        key: const PageStorageKey('club-book-edit'),
        bottomInset: _bottomInset,
        slivers: [
          SliverPadding(
            padding: const EdgeInsets.only(top: 22),
            sliver: SliverToBoxAdapter(
              child: CurrentBookEditor(
                key: ValueKey(book.id),
                book: book,
                source: switch (_access) {
                  BookAccess(ownCopies: true) =>
                    'Everyone adds their own copy. Change the link, or share the file if it\'s a free book.',
                  // a book from before own copies can only stay shared
                  BookAccess(shared: true, canCheck: true) =>
                    'Your file is shared with the bookclub.',
                  _ => null,
                },
                onSource: () => _changeSource(book, _access!),
                onAudiobook: () => _changeAudiobook(book),
                onSave: (title, cover) => _saveBook(book, title, cover),
                onCancel: _closeEditor,
                onChanged: (changed) => _bookEdits = changed,
                onFinish: () => _finishBook(book),
                onDrop: () => _dropBook(book),
                onRemove: () => _removeBook(book),
              ),
            ),
          ),
        ],
      );
    }

    BookProgress of(ClubMember m) => progress[m.userId] ?? BookProgress.none;
    final mine = progress[_myId] ?? BookProgress.none;
    final others = members.where((m) => m.userId != _myId).toList()
      ..sort((a, b) {
        final byProgress = BookProgress.compare(of(a), of(b));
        return byProgress != 0
            ? byProgress
            : a.username.toLowerCase().compareTo(b.username.toLowerCase());
      });

    return ProfileTabScroll(
      key: const PageStorageKey('club-book'),
      bottomInset: _bottomInset,
      slivers: [
        SliverPadding(
          padding: const EdgeInsets.fromLTRB(kClubSide, 22, kClubSide, 30),
          sliver: SliverToBoxAdapter(
            child: Stack(
              children: [
                Center(
                  child: CurrentBookView(
                    book: book,
                    me: members.where((m) => m.userId == _myId).firstOrNull,
                    mine: mine,
                    onRead: () => _read(book),
                    onHold: canEdit ? () => _setEditing(true) : null,
                  ),
                ),
                // beside the cover
                if (canEdit)
                  Positioned(
                    top: 0,
                    right: 0,
                    child: SectionLink('Edit', () => _setEditing(true)),
                  ),
              ],
            ),
          ),
        ),
        if (_hasOwnCopy || _access?.ownCopies == true)
          SliverPadding(
            padding: const EdgeInsets.fromLTRB(kClubSide, 0, kClubSide, 26),
            sliver: SliverToBoxAdapter(
              child: OwnCopyRow(
                added: _hasOwnCopy,
                needed: _access?.file == 'own',
                onTap: () => _openOwnCopy(book),
              ),
            ),
          ),
        if (others.isNotEmpty) ...[
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(kClubSide, 0, kClubSide, 6),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('How everyone is doing',
                      style: GoogleFonts.breeSerif(fontSize: 19)),
                  const SizedBox(height: 2),
                  Text(BookProgress.summary(members.map(of)),
                      style:
                          GoogleFonts.figtree(fontSize: 13, color: context.colors.textHint)),
                ],
              ),
            ),
          ),
          SliverList.builder(
            itemCount: others.length,
            itemBuilder: (_, i) => ClubMemberRow(
              member: others[i],
              isMe: false,
              reading: of(others[i]),
            ),
          ),
          const SliverToBoxAdapter(child: SizedBox(height: 30)),
        ],
        if (mine.status == ReadingStatus.reading ||
            mine.status == ReadingStatus.notStarted)
          SliverToBoxAdapter(
            child: QuietAction(
              text:
                  'Not finishing this one? You\'ll be counted as DNF, and you can change your mind by reading on.',
              link: 'DNF Book',
              onTap: () => _dnf(book),
            ),
          ),
      ],
    );
  }

  Widget _membersTab() {
    if (!isMember) {
      return _locked('club-members', 'Join to see who is in this bookclub.');
    }
    return ProfileTabScroll(
      key: const PageStorageKey('club-members'),
      bottomInset: _bottomInset,
      slivers: [
        if (members.isEmpty)
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.only(top: 40),
              child: Center(
                child: membersFailed
                    ? Column(
                        children: [
                          Text('Couldn\'t load the members.',
                              style: GoogleFonts.figtree(fontSize: 15)),
                          TextButton(
                            onPressed: _refreshMembers,
                            child: Text('Try again',
                                style: GoogleFonts.figtree(
                                    color: context.colors.accent,
                                    fontWeight: FontWeight.w600)),
                          ),
                        ],
                      )
                    : const CircularProgressIndicator(),
              ),
            ),
          )
        else ...[
          if (canEdit)
            SliverToBoxAdapter(
              child: Align(
                alignment: Alignment.centerRight,
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(0, 8, 8, 0),
                  child: TextButton(
                    onPressed: _manageMembers,
                    child: Text('Manage members',
                        style: GoogleFonts.figtree(
                            fontSize: 14,
                            fontWeight: FontWeight.w600,
                            color: context.colors.accent)),
                  ),
                ),
              ),
            )
          else
            const SliverToBoxAdapter(child: SizedBox(height: 10)),
          SliverList.builder(
            itemCount: members.length,
            itemBuilder: (_, i) => ClubMemberRow(
              member: members[i],
              isMe: members[i].userId == _myId,
            ),
          ),
        ],
      ],
    );
  }

  // ───────────────────────── header + body ─────────────────────────

  Widget _joinPill() {
    final waiting = _joinStatus == 'pending';
    if (waiting) return const ProfilePill('Request pending', null);
    return ProfilePill(
      _isRequestingJoin
          ? (_openToJoin ? 'Joining...' : 'Sending...')
          : (_openToJoin ? 'Join bookclub' : 'Request to join'),
      _requestToJoin,
      filled: true,
    );
  }

  Widget _content() {
    final club = bookclub!;
    // a private club's link stays with the owner and admins
    final canShare = canEdit || club['is_private'] == false;

    return RefreshIndicator(
      color: context.colors.brand,
      onRefresh: _refreshAll,
      // the tabs scroll inside the sideways pages, inside this
      notificationPredicate: (n) => n.depth == 2,
      child: NestedScrollView(
        headerSliverBuilder: (context, _) => [
          SliverToBoxAdapter(
            child: ClubHeader(
              name: club['name'] as String,
              bio: club['bio'] as String?,
              imageUrl: club['image_url'] as String?,
              ownerName: ownerUsername,
              ownerAvatar: ownerAvatarUrl,
              onOwner: () => openProfile(context, club['owner_id'] as String?),
              completed: pastBooks.where((b) => !b.dropped).length,
              members: memberCount,
              acorns: clubAcorns,
              onMembers: () => _tabs.animateTo(2),
              buttons: [
                if (canEdit) ProfilePill('Edit bookclub', _openSettings),
                if (membershipChecked && !isMember) _joinPill(),
                if (canShare)
                  Builder(
                    builder: (button) =>
                        ProfilePill('Share bookclub', () => _share(button)),
                  ),
              ],
            ),
          ),
          SliverOverlapAbsorber(
            handle: NestedScrollView.sliverOverlapAbsorberHandleFor(context),
            sliver: SliverPersistentHeader(
              pinned: true,
              delegate: ProfileTabsDelegate(_tabs, _tabItems),
            ),
          ),
        ],
        body: TabBarView(
          controller: _tabs,
          children: [_detailsTab(), _bookTab(), _membersTab()],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    // the height of the header, whose title grows with the phone's text size
    final headerHeight =
        headerTop(context) + 52 + MediaQuery.textScalerOf(context).scale(16);
    return PopScope(
      canPop: !_editing,
      onPopInvokedWithResult: (popped, _) {
        if (!popped) _back();
      },
      child: Scaffold(
        backgroundColor: context.colors.page,
        body: Stack(
          children: [
            SafeArea(
              bottom: false,
              child: Padding(
                // clears the header, with or without a status bar
                padding: EdgeInsets.only(
                  top: (headerHeight - MediaQuery.paddingOf(context).top)
                      .clamp(0.0, headerHeight),
                ),
                child: isLoading
                    ? const Center(child: CircularProgressIndicator())
                    : bookclub == null
                        ? Center(
                            child: Text('Bookclub not found.',
                                style: GoogleFonts.figtree(fontSize: 14)),
                          )
                        : _content(),
              ),
            ),
            CurvedNavbar(
              selectedIndex: selectedIndex,
              onChanged: (index) => setState(() => selectedIndex = index),
              onUploadBook: () {},
              controller: _editController,
            ),
            GoBackHeaderTab(
              pageName: 'Bookclub',
              goBackLabel: 'Go Back',
              onPressed: _back,
              // Only owner/admin can edit.
              icon: canEdit ? 'assets/svgs/edit_pen.svg' : null,
              onIconPressed: canEdit ? _openSettings : null,
            ),
          ],
        ),
      ),
    );
  }
}
