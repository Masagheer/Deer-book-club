import 'dart:io';
import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:deer_bookclub_app/services/safety_service.dart';
import 'package:deer_bookclub_app/widgets/popups/report_sheet.dart';
import 'package:deer_bookclub_app/services/bookclub_service.dart';
import 'package:deer_bookclub_app/services/local_storage_service.dart';
import 'package:deer_bookclub_app/services/network_guard.dart';
import 'package:deer_bookclub_app/services/open_profile.dart';
import 'package:deer_bookclub_app/screens/epub/epub_reader_page.dart';
import 'package:deer_bookclub_app/widgets/avatars/user_avatar.dart';

import 'bookclub_settings_page.dart';
import 'current_book_page.dart';
// import 'votes_page.dart';
// import 'past_books.dart';
import 'bookclubs_page.dart';

import '../../services/epub_service.dart';
import 'package:deer_bookclub_app/models/book.dart';

import 'package:deer_bookclub_app/widgets/curved_navbar_controller.dart';
import 'package:deer_bookclub_app/controllers/library_edit_controller.dart';
import 'package:deer_bookclub_app/widgets/headers/go_back_header_tab.dart';
import 'package:deer_bookclub_app/widgets/tiles/stat_item.dart';
// import 'package:deer_bookclub_app/widgets/cards/announcement_card.dart';
// import 'package:deer_bookclub_app/widgets/cards/book_poll_carrd.dart';
import 'package:deer_bookclub_app/widgets/headers/section_header.dart';
import 'package:deer_bookclub_app/widgets/popups/bookclub_popup.dart';
// import 'package:deer_bookclub_app/widgets/buttons/Invite_link.dart';
import 'package:deer_bookclub_app/widgets/headers/footer.dart';
import 'package:deer_bookclub_app/widgets/cards/book_thumbnail.dart';
import 'package:deer_bookclub_app/widgets/buttons/gradient_button.dart';
import 'package:deer_bookclub_app/services/format_date.dart';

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
import 'package:deer_bookclub_app/services/image_cache.dart';
//I get an error: target of URI doesnt exist: package:deer_bookclub_app/screens/completion/past_book_cache.dart
class BookclubDetailsPage extends StatefulWidget {
  final String bookclubId;

  const BookclubDetailsPage({
    super.key,
    required this.bookclubId,
  });

  @override
  State<BookclubDetailsPage> createState() => _BookclubDetailsState();
}

class _BookclubDetailsState extends State<BookclubDetailsPage> {
  int selectedIndex = 1;
  final EpubService _epubService = EpubService();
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

  Widget? _buildJoinButton() {
    if (_joinStatus == 'approved') {
      return null;
    }

    final Widget button;

    if (_joinStatus == 'pending') {
      button = IgnorePointer(
        child: Opacity(
          opacity: 0.65,
          child: GradientButton(
            label: 'Request Pending',
            onPressed: () {},
          ),
        ),
      );
    } else if (_joinStatus == 'denied') {
      button = IgnorePointer(
        child: Opacity(
          opacity: 0.65,
          child: GradientButton(
            label: 'Request Denied',
            onPressed: () {},
          ),
        ),
      );
    } else {
      button = GradientButton(
        label: _isRequestingJoin
            ? (_openToJoin ? 'Joining...' : 'Sending...')
            : (_openToJoin ? 'Join Bookclub' : 'Request to Join'),
        onPressed: _requestToJoin,
      );
    }

    return button;
  }

  @override
  void dispose() {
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
    try {
      final rows = List<Map<String, dynamic>>.from(await supabase
          .from('bookclub_members')
          .select('user_id, role')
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
    } catch (e) {
      debugPrint('REFRESH MEMBERS ERROR: $e');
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
            .select('id, name, bio, image_url, owner_id, created_at, rules_enabled, rules')
            .eq('id', widget.bookclubId)
            .maybeSingle()
            .then((row) => row),
        // only members may read this list, so it is empty for everyone else
        supabase
            .from('bookclub_members')
            .select('user_id, role, rules_seen, social_seen')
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
      });
    } catch (error) {
      debugPrint('Failed to fetch bookclub: $error');

      if (!mounted) return;

      setState(() {
        isLoading = false;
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
        });
        return;
      }

      debugPrint('📚 CURRENT BOOK LOADED: $data');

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
        startedAt: data['created_at'] as String?,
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
        startedAt: book.startedAt,
      );

      await _localStorage.saveCurrentBook(
        widget.bookclubId,
        currentBookToSave.toJson(),
      );

      setState(() {
        currentBook = currentBookToSave;
      });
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
      final pickedPath = await _epubService.pickEpubFile();

      if (pickedPath == null) {
        return;
      }

      if (!mounted) return;

      setState(() {
        isUploadingBook = true;
      });

      final book = await _epubService.uploadBookToBookclub(
        bookclubId: widget.bookclubId,
        epubPath: pickedPath,
      );

      if (!mounted) return;

      setState(() {
        currentBook = book;
        isUploadingBook = false;
      });
    } catch (e) {
      debugPrint('Failed to upload book: $e');

      if (!mounted) return;

      setState(() {
        isUploadingBook = false;
      });

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Failed to upload book.'),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return LibraryEditScope(
      controller: _editController,
      child: Scaffold(
        backgroundColor: Colors.white,
        body: Stack(
          children: [
            SafeArea(
              child: isLoading
                  ? const Center(
                      child: CircularProgressIndicator(),
                    )
                  : bookclub == null
                      ? Center(
                          child: Text(
                            'Bookclub not found.',
                            style: GoogleFonts.figtree(
                              fontSize: 14,
                            ),
                          ),
                        )
                      : SingleChildScrollView(
                          padding: const EdgeInsets.only(
                            top: 70,
                            left: 24,
                            right: 24,
                            bottom: 140,
                          ),
                          child: Column(
                            crossAxisAlignment:
                                CrossAxisAlignment.center,
                            children: [
                              // ------------------------------------------------
                              // BASIC BOOKCLUB INFO
                              // ------------------------------------------------

                              BookclubBasicInfoCard(
                                bookclubName:
                                    bookclub!['name'] as String,
                                bookclubBio:
                                    bookclub!['bio'] as String?,
                                imageUrl:
                                    bookclub!['image_url'] as String?,
                                ownerUsername:
                                    ownerUsername,
                                ownerAvatarUrl:
                                    ownerAvatarUrl,
                                onOwnerTap: () => openProfile(context, bookclub!['owner_id'] as String?),
                                
                              ),

                              // social media links row (only if member and links exist)

                              // if (isMember && _socialLinks.isNotEmpty) ...[
                              //   SocialLinksRow(links: _socialLinks),
                              //   const SizedBox(height: 20),
                              // ],

                              // ------------------------------------------------
                              // STATS
                              // ------------------------------------------------

                              Row(
                                mainAxisAlignment:
                                    MainAxisAlignment.spaceEvenly,
                                children: [
                                  StatItem(
                                    number: pastBooks.length.toString(),
                                    label: "Completed",
                                  ),

                                  // members count
                                  canEdit
                                    ? GestureDetector(
                                        behavior: HitTestBehavior.opaque,
                                        onTap: () async {
                                          await Navigator.push(
                                            context,
                                            MaterialPageRoute(
                                              builder: (_) => ManageMembersPage(
                                                bookclubId: widget.bookclubId,
                                              ),
                                            ),
                                          );
                                          // refresh the count after returning
                                          if (mounted) _refreshMembers();
                                        },
                                        child: StatItem(
                                          number: memberCount.toString(),
                                          label: "Members",
                                        ),
                                      )
                                    : StatItem(
                                        number: memberCount.toString(),
                                        label: "Members",
                                      ),

                                  // StatItem(
                                  //   number: formatDate(
                                  //     bookclub!['created_at']
                                  //         as String?,
                                  //   ),
                                  //   label: "Created",
                                  // ),

                                  StatItem(
                                    number: clubAcorns.toString(),
                                    label: "Acorns",
                                  ),
                                ],
                              ),

                              const SizedBox(height: 15),

                              Divider(
                                color:
                                    Colors.black.withOpacity(0.1),
                              ),

                              const SizedBox(height: 15),

                              if (isMember) ...[
                                YearEndCards(
                                  clubId: widget.bookclubId,
                                  padding: const EdgeInsets.only(bottom: 14),
                                ),
                                SocialEntryCard(
                                  links: socialLinks,
                                  onTap: () async {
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
                                  },
                                ),
                                const SizedBox(height: 24),
                              ],

                              // ------------------------------------------------
                              // CURRENT BOOK
                              // ------------------------------------------------

                              isMember ?
                              CurrentBookSection(
                                currentBook: currentBook,
                                isUploadingBook: isUploadingBook,
                                canUpload: canEdit,
                                lastFinished: pastBooks
                                    .where((b) => b.source == 'app')
                                    .firstOrNull
                                    ?.book
                                    .title,

                                onSelectBook: selectBook,

                                onViewMore: () async {
                                  final result = await Navigator.push<String>(
                                    context,
                                    MaterialPageRoute(
                                      builder: (context) => CurrentBookPage(
                                        bookclubId: widget.bookclubId,
                                        currentBook: currentBook!,
                                      ),
                                    ),
                                  );

                                  if (!mounted) return;

                                  if (result == 'deleted') {
                                    // Instant: clear the cache and the screen, no network wait
                                    await _localStorage.deleteCurrentBook(widget.bookclubId);
                                    if (!mounted) return;
                                    setState(() => currentBook = null);
                                  } else if (result == 'updated') {
                                    await loadCurrentBook(); // title changed, so refetch
                                    _loadPastBooks();
                                  }
                                },

                                // onViewMore: () async {
                                //   final bookWasDeleted = await Navigator.push<bool>(
                                //     context,
                                //     MaterialPageRoute(
                                //       builder: (context) => CurrentBookPage(
                                //         bookclubId: widget.bookclubId,
                                //         currentBook: currentBook!,
                                //       ),
                                //     ),
                                //   );

                                //   if (bookWasDeleted == true) {
                                //     await loadCurrentBook();
                                //   }
                                // },
                              )
                              :
                              SizedBox()
                              ,

                              // ------------------------------------------------
                              // ANNOUNCEMENTS
                              // ------------------------------------------------

                              // SectionHeader(
                              //   title: "Announcements",
                              //   action: "View All",
                              //   onTap: () {},
                              // ),

                              // const SizedBox(height: 18),

                              // AnnouncementCard(
                              //   title:
                              //       "Meeting this Friday at 7pm",
                              //   message:
                              //       "Read until Chapter 6 by next week. Discussion on Whatsapp",
                              //   date: "21/2/2025",
                              //   time: "07: 00 PM",
                              // ),

                              // const SizedBox(height: 0),

                              // AnnouncementCard(
                              //   title:
                              //       "We’re extending the deadline",
                              //   message: "Thats it folks",
                              //   date: "21/2/2025",
                              //   time: "07: 00 PM",
                              // ),

                              // const SizedBox(height: 24),

                              // ------------------------------------------------
                              // BOOK POLL
                              // ------------------------------------------------

                              // SectionHeader(
                              //   title: "Book Poll",
                              //   action: "View Votes",
                              //   onTap: () {
                              //     Navigator.push(
                              //       context,
                              //       MaterialPageRoute(
                              //         builder: (context) =>
                              //             VotesPage(),
                              //       ),
                              //     );
                              //   },
                              // ),

                              // const SizedBox(height: 20),

                              // PollCard(),

                              // const SizedBox(height: 0),

                              // PollCard(),

                              // const SizedBox(height: 20),

                              // ------------------------------------------------
                              // PAST BOOKS
                              // ------------------------------------------------

                              // SectionHeader(
                              //   title: "Past Books",
                              //   action: "View All",
                              //   onTap: () {
                              //     Navigator.push(
                              //       context,
                              //       MaterialPageRoute(
                              //         builder: (context) =>
                              //             PastBooksPage(),
                              //       ),
                              //     );
                              //   },
                              // ),

                              // const SizedBox(height: 20),

                              // Row(
                              //   mainAxisAlignment:
                              //       MainAxisAlignment.start,
                              //   children: [
                              //     BookThumbnail(
                              //       bookPath: "",
                              //       bookTitle:
                              //           "House Of Hollow",
                              //       bookAuthor:
                              //           "Rachel Gillig",
                              //       bookCoverURL:
                              //           "assets/bookcover4.png",
                              //       starRating: "4.3",
                              //       bookSize: "small",
                              //       onClick: () {},
                              //     ),

                              //     const SizedBox(width: 7),

                              //     BookThumbnail(
                              //       bookPath: "",
                              //       bookTitle: "The Likeness",
                              //       bookAuthor:
                              //           "Tana French",
                              //       bookCoverURL:
                              //           "assets/bookcover.png",
                              //       starRating: "4.3",
                              //       bookSize: "small",
                              //       onClick: () {},
                              //     ),

                              //     const SizedBox(width: 7),

                              //     BookThumbnail(
                              //       bookPath: "",
                              //       bookTitle:
                              //           "House Of Hollow",
                              //       bookAuthor:
                              //           "Rachel Gillig",
                              //       bookCoverURL:
                              //           "assets/bookcover2.png",
                              //       starRating: "4.3",
                              //       bookSize: "small",
                              //       onClick: () {},
                              //     ),
                              //   ],
                              // ),

                              // const SizedBox(height: 15),

                              // Divider(
                              //   color:
                              //       Colors.black.withOpacity(0.1),
                              // ),

                              // const SizedBox(height: 10),

                              if (isMember && (pastBooks.isNotEmpty || canEdit)) ...[
                                PastBooksSection(
                                  books: pastBooks,
                                  onOpen: _openPastBook,
                                  onAdd: canEdit ? _addPastBook : null,
                                ),
                                const SizedBox(height: 15),
                                Divider(color: Colors.black.withOpacity(0.1)),
                                const SizedBox(height: 10),
                              ],

                              // ------------------------------------------------
                              // RULES
                              // ------------------------------------------------
                              _hasRules ?
                              GestureDetector(
                                onTap: () {
                                  showBookclubRulesPopup(
                                    context,
                                  );
                                },
                                child: Row(
                                  mainAxisAlignment:
                                      MainAxisAlignment.spaceBetween,
                                  children: [
                                    Row(
                                      children: [
                                        SvgPicture.asset(
                                          "assets/svgs/badge.svg",
                                          width: 13,
                                        ),
                                        const SizedBox(width: 10),
                                        Text(
                                          "Bookclub Rules",
                                          style:
                                              GoogleFonts.breeSerif(
                                            fontSize: 14,
                                          ),
                                        ),
                                      ],
                                    ),
                                    const Icon(
                                      Icons
                                          .arrow_forward_ios_rounded,
                                      size: 18,
                                      color: Color(0xFFE74265),
                                    ),
                                  ],
                                ),
                              )
                              :
                              SizedBox(),

                              if (isMember && !canEdit)
                                Align(
                                  alignment: Alignment.centerLeft,
                                  child: TextButton.icon(
                                    onPressed: () => showReportSheet(
                                      context,
                                      kind: ReportKind.bookclub,
                                      id: widget.bookclubId,
                                    ),
                                    icon: const Icon(Icons.flag_outlined,
                                        size: 18, color: Color(0xFF8A8A8A)),
                                    label: Text('Report bookclub',
                                        style: GoogleFonts.figtree(
                                            fontSize: 14,
                                            color: const Color(0xFF8A8A8A))),
                                  ),
                                ),

                              // ------------------------------------------------
                              // LEAVE BOOKCLUB
                              // ------------------------------------------------
                              
                              isMember ?
                                canEdit ?
                                Footer(
                                  description:
                                      "Deleting the Bookclub will delete everything related to the bookclub including the books, book progress, and discussions.",
                                  link: "Delete Bookclub",
                                  spacing: 10,
                                  onTap: () async {
                                    final online = await NetworkGuard.ensureOnline(
                                      context,
                                      message: 'You\'re not connected to the internet.',
                                    );

                                    if (!online || !context.mounted) {
                                      return;
                                    }

                                    showDeleteBookclubPopup(context);
                                  },
                                )
                                :
                                Footer(
                                  description:
                                      "Leaving the Bookclub will remove everything related to the bookclub including the books, book progress, and discussions.",
                                  link: "Leave Bookclub",
                                  spacing: 10,
                                  onTap: () async {
                                    final online = await NetworkGuard.ensureOnline(
                                      context,
                                      message: 'You\'re not connected to the internet.',
                                    );

                                    if (!online || !context.mounted) {
                                      return;
                                    }

                                    showBookclubPopup(context);
                                  },
                                )
                              :
                              SizedBox()
                              ,
                            ],
                          ),
                        ),
            ),

            // join button
            if (!isLoading && bookclub != null && membershipChecked && !isMember)
              Positioned(
                left: 24,
                right: 24,
                bottom: 180,
                child: _buildJoinButton() ?? const SizedBox.shrink(),
              ),

            // ------------------------------------------------
            // NAVBAR
            // ------------------------------------------------

            CurvedNavbar(
              selectedIndex: selectedIndex,
              onChanged: (index) {
                setState(() {
                  selectedIndex = index;
                });
              },
              onUploadBook: () {},
              controller: _editController,
            ),

            // ------------------------------------------------
            // HEADER
            // ------------------------------------------------

            GoBackHeaderTab(
              pageName: "Bookclub Details",
              goBackLabel: "Go Back",
              onPressed: () {
                Navigator.pop(context, bookclubWasUpdated);
              },

              // Only owner/admin can edit.
              icon: canEdit
                  ? 'assets/svgs/edit_pen.svg'
                  : null,

              onIconPressed: canEdit
                ? () async {
                    final online = await NetworkGuard.ensureOnline(
                      context,
                      message: 'You\'re not connected to the internet.',
                    );

                    if (!online || !context.mounted) {
                      return;
                    }

                    final result = await Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (context) => BookclubSettingsPage(
                          bookclubId: widget.bookclubId,
                        ),
                      ),
                    );

                    if (!mounted) return;

                    if (result == 'updated') {
                      await fetchBookclub();

                      // Remember that something changed so
                      // BookclubPage can refresh when we go back.
                      setState(() {
                        bookclubWasUpdated = true;
                      });
                    }

                    if (result == 'deleted') {
                      Navigator.pop(context, true);
                    }
                  }
                : null,
            ),
          ],
        ),
      ),
    );
  }
}

// ================================================================
// CURRENT BOOK SECTION
// ================================================================

  class CurrentBookSection extends StatelessWidget {
    final Book? currentBook;
    final VoidCallback onSelectBook;
    final VoidCallback onViewMore;
    final bool isUploadingBook;
    final bool canUpload; // owner / admin only
    final String? lastFinished; // title of the book the club just finished

    const CurrentBookSection({
      super.key,
      required this.currentBook,
      required this.onSelectBook,
      required this.onViewMore,
      required this.isUploadingBook,
      required this.canUpload,
      this.lastFinished,
    });

    @override
    Widget build(BuildContext context) {
      return Column(
        children: [
          SectionHeader(
            title: "Current Book",
            // members only get "View More" when there is a book, otherwise no action
            action: currentBook == null
                ? (canUpload ? "Upload Epub Book" : "")
                : "View More",
            onTap: currentBook == null
                ? (canUpload ? onSelectBook : () {})
                : onViewMore,
          ),

          const SizedBox(height: 20),

          if (isUploadingBook)
            Container(
              height: 220,
              width: 150,
              decoration: BoxDecoration(
                color: Colors.grey.shade200,
                borderRadius: BorderRadius.circular(12),
              ),
              child: const Center(child: CircularProgressIndicator()),
            )
          else if (currentBook == null)
            _EmptyBookCard(
              canUpload: canUpload,
              lastFinished: lastFinished,
              onTap: canUpload ? onSelectBook : null,
            )
          else
            BookThumbnail(
              bookPath: currentBook!.path,
              bookTitle: currentBook!.title,
              bookAuthor: currentBook!.author,
              bookCoverURL: currentBook!.coverPath ??
                  currentBook!.coverUrl ??
                  'assets/bookplaceholder.png',
              bookSize: "large",
              progress: 0,
              onClick: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => EpubReaderPage(book: currentBook!),
                  ),
                );
              },
            ),

          const SizedBox(height: 24),
        ],
      );
    }
  }

// class CurrentBookSection extends StatelessWidget {
//   final Book? currentBook;
//   final VoidCallback onSelectBook;
//   final VoidCallback onViewMore;
//   final bool isUploadingBook;

//   const CurrentBookSection({
//     super.key,
//     required this.currentBook,
//     required this.onSelectBook,
//     required this.onViewMore,
//     required this.isUploadingBook,
//   });

//   void openCurrentBook() {
    
//   }

//   @override
//   Widget build(BuildContext context) {
//     return Column(
//       children: [
//         SectionHeader(
//           title: "Current Book",
//           action: currentBook == null
//               ? "Upload Epub Book"
//               : "View More",
//           onTap: currentBook == null
//               ? onSelectBook
//               : onViewMore,
//         ),

//         const SizedBox(height: 20),

//         if (isUploadingBook)
//           Container(
//             height: 220,
//             width: 150,
//             decoration: BoxDecoration(
//               color: Colors.grey.shade200,
//               borderRadius: BorderRadius.circular(12),
//             ),
//             child: const Center(
//               child: CircularProgressIndicator(),
//             ),
//           )
//         else if (currentBook == null)
//           _EmptyBookCard(
//             onTap: onSelectBook,
//           )
//         else
//           BookThumbnail(
//             bookPath: currentBook!.path,
//             bookTitle: currentBook!.title,
//             bookAuthor: currentBook!.author,
//             bookCoverURL: currentBook!.coverPath ?? currentBook!.coverUrl ?? 'assets/bookplaceholder.png',
//             bookSize: "large",
//             progress: 0,
//             onClick: () {
//               Navigator.push(
//                 context,
//                 MaterialPageRoute(
//                   builder: (_) => EpubReaderPage(book: currentBook!),
//                 ),
//               );
//             },
//           ),

//         const SizedBox(height: 24),
//       ],
//     );
//   }
// }

  class _EmptyBookCard extends StatelessWidget {
    final VoidCallback? onTap;
    final bool canUpload;
    final String? lastFinished;

    const _EmptyBookCard({
      required this.onTap,
      required this.canUpload,
      this.lastFinished,
    });

    @override
    Widget build(BuildContext context) {
      return GestureDetector(
        onTap: onTap,
        child: Column(
          children: [
            Container(
              width: 132,
              height: 200,
              decoration: BoxDecoration(
                color: const Color(0xFFFCC6C8),
                borderRadius: BorderRadius.circular(6),
              ),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Image.asset('assets/book_icon.png', width: 50, height: 50),
                  const SizedBox(height: 10),
                  Text(
                    lastFinished == null
                        ? "No Book Selected"
                        : "Pick Another Book",
                    textAlign: TextAlign.center,
                    style: GoogleFonts.figtree(fontSize: 12, color: Colors.white),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 6),
            if (lastFinished != null) ...[
              Text(
                "You finished $lastFinished!",
                textAlign: TextAlign.center,
                style: GoogleFonts.breeSerif(fontSize: 15),
              ),
              const SizedBox(height: 4),
            ],
            Text(
              canUpload ? "Click to Upload Book" : "No book yet",
              style: GoogleFonts.figtree(
                fontSize: 12,
                fontWeight: FontWeight.w600,
                color: Colors.black,
              ),
            ),
            const SizedBox(height: 2),
            Text(
              canUpload
                  ? "Only epub allowed"
                  : "An admin will choose the next book",
              style: GoogleFonts.figtree(
                fontSize: 10,
                color: const Color(0xFFA2A2A2),
              ),
            ),
          ],
        ),
      );
    }
  }

// class _EmptyBookCard extends StatelessWidget {
//   final VoidCallback onTap;

//   const _EmptyBookCard({
//     required this.onTap,
//   });

//   @override
//   Widget build(BuildContext context) {
//     return GestureDetector(
//       onTap: onTap,
//       child: Column(
//         children: [
//           Container(
//             width: 132,
//             height: 200,
//             decoration: BoxDecoration(
//               color: const Color(0xFFFCC6C8),
//               borderRadius: BorderRadius.circular(6),
//               // image: Image.asset('assets/bookplaceholder.png'),
//             ),
//             child: Column(
//               mainAxisAlignment: MainAxisAlignment.center,
//               children: [
//                 Image.asset('assets/book_icon.png',
//                 width: 50,
//                 height: 50,
//                 ),

//                 const SizedBox(height: 10),

//                 Text(
//                   "No Book Selected",
//                   textAlign: TextAlign.center,
//                   style: GoogleFonts.figtree(
//                     fontSize: 12,
//                     color: Colors.white,
//                   ),
//                 ),
//               ],
//             ),
//           ),

//           const SizedBox(height: 6),

//           Text(
//             "Click to Upload Book",
//             style: GoogleFonts.figtree(
//               fontSize: 12,
//               fontWeight: FontWeight.w600,
//               color: Colors.black,
//             ),
//           ),

//           const SizedBox(height: 2),

//           Text(
//             "Only epub allowed",
//             style: GoogleFonts.figtree(
//               fontSize: 10,
//               color: const Color(0xFFA2A2A2),
//             ),
//           ),
//         ],
//       ),
//     );
//   }
// }

// ================================================================
// BASIC BOOKCLUB INFO CARD
// ================================================================

class BookclubBasicInfoCard extends StatelessWidget {
  final String bookclubName;
  final String? bookclubBio;
  final String? imageUrl;
  final String? ownerUsername;
  final String? ownerAvatarUrl;
  final VoidCallback? onOwnerTap;

  const BookclubBasicInfoCard({
    super.key,
    required this.bookclubName,
    required this.bookclubBio,
    required this.imageUrl,
    required this.ownerUsername,
    required this.ownerAvatarUrl,
    this.onOwnerTap,
  });

  @override
  Widget build(BuildContext context) {
    final bool hasBookclubImage =
        imageUrl != null && imageUrl!.isNotEmpty;

    final bool hasOwnerAvatar =
        ownerAvatarUrl != null &&
        ownerAvatarUrl!.isNotEmpty;

    return Column(
      children: [
        // ------------------------------------------------
        // BOOKCLUB IMAGE
        // ------------------------------------------------

        Container(
          width: 100,
          height: 100,
          decoration: const BoxDecoration(
            shape: BoxShape.circle,
          ),
          clipBehavior: Clip.antiAlias,
          child: hasBookclubImage
              ? (imageUrl!.startsWith('http://') || imageUrl!.startsWith('https://'))
                  ? Image(
                      image: netImage(imageUrl!),
                      fit: BoxFit.cover,
                      errorBuilder: (context, error, stackTrace) {
                        return Image.file(
                          File(imageUrl!),
                          fit: BoxFit.cover,
                          errorBuilder: (context, error, stackTrace) {
                            return Image.asset(
                              'assets/default_bookclub.png',
                              fit: BoxFit.cover,
                            );
                          },
                        );
                      },
                    )
                  : (imageUrl!.startsWith('/') || imageUrl!.contains('\\'))
                      ? Image.file(
                          File(imageUrl!),
                          fit: BoxFit.cover,
                          errorBuilder: (context, error, stackTrace) {
                            return Image.asset(
                              'assets/default_bookclub.png',
                              fit: BoxFit.cover,
                            );
                          },
                        )
                      : Image.asset(
                          'assets/default_bookclub.png',
                          fit: BoxFit.cover,
                        )
              : Image.asset(
                  'assets/default_bookclub.png',
                  fit: BoxFit.cover,
                ),
        ),

        const SizedBox(height: 12),

        // ------------------------------------------------
        // TITLE
        // ------------------------------------------------

        Text(
          bookclubName,
          textAlign: TextAlign.center,
          style: GoogleFonts.breeSerif(
            fontSize: 18,
            color: Colors.black,
          ),
        ),

        const SizedBox(height: 2),

        // ------------------------------------------------
        // OWNER
        // ------------------------------------------------

        GestureDetector(
          onTap: onOwnerTap,
          behavior: HitTestBehavior.opaque,
          child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            CircleAvatar(
              radius: 12,
              backgroundImage: avatarProvider(ownerAvatarUrl),
            ),

            const SizedBox(width: 8),

            Text(
              ownerUsername ?? "Unknown",
              style: GoogleFonts.breeSerif(
                fontSize: 12,
              ),
            ),

            const SizedBox(width: 6),

            SvgPicture.asset(
              "assets/svgs/badge.svg",
              width: 12,
            ),
          ],
        )
      ),

        const SizedBox(height: 30),

        // ------------------------------------------------
        // BIO
        // ------------------------------------------------

        Padding(
          padding:
              const EdgeInsets.symmetric(horizontal: 18),
          child: Text(
            bookclubBio == null || bookclubBio!.isEmpty
                ? "No bio yet."
                : bookclubBio!,
            textAlign: TextAlign.center,
            style: GoogleFonts.breeSerif(
              fontSize: 12,
              color: Colors.black,
            ),
          ),
        ),

        const SizedBox(height: 0),

        // ------------------------------------------------
        // INVITE LINK
        // ------------------------------------------------

        // InviteLink(),

        const SizedBox(height: 20),
      ],
    );
  }
}
