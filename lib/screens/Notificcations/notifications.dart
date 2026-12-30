import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:deer_bookclub_app/models/AppNotification.dart';
import 'package:deer_bookclub_app/services/network_guard.dart';
import 'package:deer_bookclub_app/widgets/headers/go_back_header_tab.dart';
import 'package:deer_bookclub_app/widgets/empty_state.dart';
import 'package:deer_bookclub_app/screens/bookclub/bookclub_details_page.dart';
import 'package:deer_bookclub_app/screens/bookclub/completion/book_completion_service.dart';
import 'package:deer_bookclub_app/screens/bookclub/completion/past_book_page.dart';
import 'package:deer_bookclub_app/models/book.dart';
import 'package:deer_bookclub_app/screens/epub/epub_reader_page.dart';
import 'package:deer_bookclub_app/screens/epub/reader/saved/save_copy_sheet.dart';
import 'package:deer_bookclub_app/services/join_request_service.dart';
import 'package:deer_bookclub_app/widgets/cards/join_request_card.dart';
import 'package:deer_bookclub_app/screens/public_profile_page.dart';
import 'package:deer_bookclub_app/screens/bookclub/bookclub_settings_page.dart'; // PendingRequestsPage
import 'package:deer_bookclub_app/widgets/cards/activity_card.dart';
import 'package:deer_bookclub_app/widgets/popups/bookclub_join_popup.dart'; // openBookclub(context, id)
import 'package:deer_bookclub_app/widgets/popups/bookclub_popup.dart'; // BookclubLeavePopup
import 'package:deer_bookclub_app/services/bookclub_service.dart';
import 'package:deer_bookclub_app/screens/year_end/year_end_page.dart';
import 'package:deer_bookclub_app/widgets/theme/app_colors.dart';

// Map<String, Map<String, dynamic>> profilesById = {};
// Map<String, Map<String, dynamic>> clubsById = {};

class NotificationService {
  final SupabaseClient supabase = Supabase.instance.client;

  Future<List<AppNotification>> fetchNotifications() async {
    final user = supabase.auth.currentUser;
    if (user == null) return [];

    final data = await supabase
        .from('notifications')
        .select()
        .eq('recipient_id', user.id)
        .order('created_at', ascending: false);

    return data
        .map<AppNotification>((row) => AppNotification.fromMap(row))
        .toList();
  }

  Future<void> markAsRead(String id) async {
    await supabase.from('notifications').update({'is_read': true}).eq('id', id);
  }

  Future<void> reviewJoinRequest({
    required String requestId,
    required bool approve,
  }) async {
    await supabase.rpc(
      'review_join_request',
      params: {'p_request_id': requestId, 'p_approve': approve},
    );
  }

  Future<List<Map<String, dynamic>>> fetchRows() async {
    final user = supabase.auth.currentUser;
    if (user == null) return [];
    final data = await supabase
        .from('notifications')
        .select()
        .eq('recipient_id', user.id)
        .order('created_at', ascending: false)
        .limit(100);
    return List<Map<String, dynamic>>.from(data);
  }

  /// My progress (0..1) on each of these books.
  Future<Map<String, double>> myProgress(List<String> bookIds) async {
    final user = supabase.auth.currentUser;
    if (user == null || bookIds.isEmpty) return {};
    final rows = await supabase
        .from('bookclub_book_progress')
        .select('bookclub_book_id, progress')
        .eq('user_id', user.id)
        .inFilter('bookclub_book_id', bookIds);
    return {
      for (final r in rows)
        r['bookclub_book_id'] as String: (r['progress'] as num).toDouble(),
    };
  }
}

class NotificationPage extends StatefulWidget {
  const NotificationPage({super.key});

  @override
  State<NotificationPage> createState() => _NotificationState();
}

class _NotificationState extends State<NotificationPage> {
  final _service = NotificationService();
  Map<String, Map<String, dynamic>> profilesById = {};
  Map<String, Map<String, dynamic>> clubsById = {};

  List<AppNotification> items = [];
  bool isLoading = true;
  Map<String, Map<String, dynamic>> raw = {};
  Map<String, double> progress = {};

  SupabaseClient get supabase_client => Supabase.instance.client;

  Map<String, Map<String, dynamic>> requestsById = {};
  String? busyRequestId;
  RealtimeChannel? _channel;

  @override
  void initState() {
    super.initState();
    load();

    final uid = supabase_client.auth.currentUser?.id;
    if (uid != null) {
      _channel = supabase_client
          .channel('notif-page-$uid')
          .onPostgresChanges(
            event: PostgresChangeEvent.insert,
            schema: 'public',
            table: 'notifications',
            filter: PostgresChangeFilter(
              type: PostgresChangeFilterType.eq,
              column: 'recipient_id',
              value: uid,
            ),
            callback: (_) => load(),
          )
          .subscribe();
    }
  }

  Future<void> clearAll() async {
    final uid = supabase_client.auth.currentUser?.id;
    if (uid == null) return;

    final confirmed = await showModalBottomSheet<bool>(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (sheetContext) => Container(
        decoration: BoxDecoration(
          color: context.colors.sheet,
          borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
        ),
        child: SafeArea(
          left: false,
          right: false,
          top: false,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(24, 24, 24, 20),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text('Clear notifications?',
                    style: GoogleFonts.breeSerif(fontSize: 24)),
                const SizedBox(height: 8),
                Text(
                  'This deletes your notifications. Join requests and invitations you haven\'t answered yet are kept.',
                  textAlign: TextAlign.center,
                  style: GoogleFonts.figtree(
                      fontSize: 16, color: context.colors.textFaint),
                ),
                const SizedBox(height: 24),
                GestureDetector(
                  onTap: () => Navigator.pop(sheetContext, true),
                  child: Container(
                    width: double.infinity,
                    height: 54,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(14),
                      gradient: const LinearGradient(
                          colors: [Color(0xFFE74265), Color(0xFFEE8095)]),
                    ),
                    child: Text('Clear all',
                        style: GoogleFonts.figtree(
                            color: Colors.white,
                            fontSize: 17,
                            fontWeight: FontWeight.w600)),
                  ),
                ),
                TextButton(
                  onPressed: () => Navigator.pop(sheetContext, false),
                  child: Text('Cancel',
                      style: GoogleFonts.figtree(
                          color: context.colors.textSoft, fontSize: 16)),
                ),
              ],
            ),
          ),
        ),
      ),
    );

    if (confirmed != true) return;

    try {
      await supabase_client
          .from('notifications')
          .delete()
          .eq('recipient_id', uid)
          .or('is_read.eq.true,type.not.in.(bookclub_join_request,bookclub_invite)');
      await load();
    } catch (e) {
      debugPrint('CLEAR NOTIFICATIONS ERROR: $e');
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Could not clear notifications.')),
      );
    }
  }

  @override
  void dispose() {
    if (_channel != null) supabase_client.removeChannel(_channel!);
    super.dispose();
  }
  
  Future<Map<String, Map<String, dynamic>>?> _pendingRequests() async {
    try {
      return {
        for (final r in await JoinRequestService.allMine())
          r['request_id'] as String: r,
      };
    } catch (e) {
      debugPrint('PENDING REQUESTS ERROR: $e');
      return null;
    }
  }

  /// Rows by id. A failure only means the cards show without these.
  Future<Map<String, Map<String, dynamic>>> _entities(
    List<String> ids,
    Future<List> Function(List<String> ids) fetch,
  ) async {
    if (ids.isEmpty) return {};
    try {
      return {
        for (final row in await fetch(ids))
          row['id'] as String: Map<String, dynamic>.from(row as Map),
      };
    } catch (e) {
      debugPrint('NOTIFICATION ENTITIES ERROR: $e');
      return {};
    }
  }

  Future<void> load() async {
    try {
      // the notifications, and the join requests still waiting for an answer
      final (rows, pending) =
          await (_service.fetchRows(), _pendingRequests()).wait;
      var result =
          rows.map<AppNotification>((r) => AppNotification.fromMap(r)).toList();

      // hide join-request notifications that are no longer pending
      if (pending != null) {
        result = result
            .where((n) =>
                n.type != 'bookclub_join_request' ||
                (n.joinRequestId != null && pending.containsKey(n.joinRequestId)))
            .toList();
      }
      final byId = pending ?? <String, Map<String, dynamic>>{};

      List<String> ids(String column) =>
          rows.map((r) => r[column]).whereType<String>().toSet().toList();

      // progress, pictures and names for the cards
      final (prog, profs, clubs) = await (
        _service.myProgress(ids('book_id')),
        _entities(ids('sender_id'), (ids) async => await supabase_client
            .rpc('get_profiles_basic', params: {'p_ids': ids}) as List),
        _entities(ids('bookclub_id'), (ids) => supabase_client
            .from('bookclubs')
            .select('id, name, image_url')
            .inFilter('id', ids)),
      ).wait;

      if (!mounted) return;
      setState(() {
        items = result;
        raw = {for (final r in rows) '${r['id']}': r};
        progress = prog;
        requestsById = byId;
        profilesById = profs;
        clubsById = clubs;
        isLoading = false;
      });
    } catch (error) {
      debugPrint('NOTIFICATIONS ERROR: $error');
      if (!mounted) return;
      setState(() => isLoading = false);
    }
  }
  // Future<void> load() async {
  //   try {
  //     final rows = await _service.fetchRows();
  //     var result = rows.map<AppNotification>((r) => AppNotification.fromMap(r)).toList();
  //     final bookIds = rows
  //         .map((r) => r['book_id'])
  //         .whereType<String>()
  //         .toSet()
  //         .toList();
  //     final prog = await _service.myProgress(bookIds);

  //     final byId = <String, Map<String, dynamic>>{};
  //     bool pendingLoaded = false;
  //     try {
  //       for (final r in await JoinRequestService.allMine()) {
  //         byId[r['request_id'] as String] = r;
  //       }
  //       pendingLoaded = true;
  //     } catch (e) {
  //       debugPrint('PENDING REQUESTS ERROR: $e');
  //     }

  //     // if (pendingLoaded) {
  //     //   result = result.where((n) =>
  //     //       n.type != 'bookclub_join_request' ||
  //     //       (n.joinRequestId != null && byId.containsKey(n.joinRequestId))).toList();
  //     // }
  //     // try {
  //     //   for (final r in await JoinRequestService.allMine()) {
  //     //     byId[r['request_id'] as String] = r;
  //     //   }
  //     // } catch (e) {
  //     //   debugPrint('PENDING REQUESTS ERROR: $e');
  //     // }

  //     if (!mounted) return;
  //     setState(() {
  //       items = result;
  //       raw = {for (final r in rows) '${r['id']}': r};
  //       progress = prog;
  //       requestsById = byId;
  //       isLoading = false;
  //     });
  //   } catch (error) {
  //     debugPrint('NOTIFICATIONS ERROR: $error');
  //     if (!mounted) return;
  //     setState(() => isLoading = false);
  //   }
  // }

  // Future<void> load() async {
  //   try {
  //     final result = await _service.fetchNotifications();
  //     if (!mounted) return;
  //     setState(() {
  //       items = result;
  //       isLoading = false;
  //     });
  //   } catch (error) {
  //     debugPrint('NOTIFICATIONS ERROR: $error');
  //     if (!mounted) return;
  //     setState(() => isLoading = false);
  //   }
  // }

  Future<void> review(AppNotification n, bool approve) async {
    if (busyRequestId != null || n.joinRequestId == null) return;

    final online = await NetworkGuard.ensureOnline(context);
    if (!online || !mounted) return;

    setState(() => busyRequestId = n.joinRequestId);
    try {
      await JoinRequestService.review(n.joinRequestId!, approve);
      await load();
    } catch (error) {
      debugPrint('REVIEW ERROR: $error');
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Could not answer the request.')),
      );
    } finally {
      if (mounted) setState(() => busyRequestId = null);
    }
  }

  // static Future<void> review(String requestId, bool approve) async {
  //   await Supabase.instance.client.rpc('review_join_request',
  //       params: {'p_request_id': requestId, 'p_approve': approve});
  // }

  // Future<void> review(AppNotification n, bool approve) async {
  //   final online = await NetworkGuard.ensureOnline(context);
  //   if (!online || !mounted || n.joinRequestId == null) return;

  //   try {
  //     await _service.reviewJoinRequest(
  //       requestId: n.joinRequestId!,
  //       approve: approve,
  //     );
  //     await _service.markAsRead(n.id); // hides the buttons
  //     await load();
  //   } catch (error) {
  //     debugPrint('REVIEW ERROR: $error');
  //     if (!mounted) return;
  //     ScaffoldMessenger.of(context).showSnackBar(
  //       const SnackBar(content: Text('Could not answer the request.')),
  //     );
  //   }
  // }

  void openClub(String bookclubId) {
    openBookclub(context, bookclubId); // the popup function, not this method
  }

  // void openBookclub(String bookclubId) {
  //   Navigator.push(
  //     context,
  //     MaterialPageRoute(
  //       builder: (context) => BookclubDetailsPage(bookclubId: bookclubId),
  //     ),
  //   );
  // }

  /// The finished book: how everyone did, your rating and the copy to save.
  Future<void> openPastBook(AppNotification n) async {
    final online = await NetworkGuard.ensureOnline(context);
    if (!online || !mounted) return;
    final bookId = (raw['${n.id}'] ?? {})['book_id'] as String?;
    if (bookId == null) return;
    try {
      final past = await BookCompletionService.loadPastBook(bookId);
      if (past == null) throw Exception('book not found');
      if (!mounted) return;
      await Navigator.push(
        context,
        MaterialPageRoute(builder: (_) => PastBookPage(past: past)),
      );
    } catch (error) {
      debugPrint('OPEN PAST BOOK ERROR: $error');
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Could not open that book.')),
      );
    }
  }

  Future<void> openSaveCopy(AppNotification n) async {
    final online = await NetworkGuard.ensureOnline(context);
    if (!online || !mounted) return;

    final bookId = (raw['${n.id}'] ?? {})['book_id'] as String?;
    if (bookId == null) return;

    try {
      final data = await supabase_client
          .from('bookclub_books')
          .select()
          .eq('id', bookId)
          .maybeSingle();
      if (data == null) throw Exception('book not found');

      final book = Book(
        path: '',
        title: data['title'] as String,
        author: data['author'] as String,
        coverPath: null,
        id: data['id'] as String,
        bookclubId: data['bookclub_id'] as String,
        coverUrl: data['cover_url'] as String?,
        epubPath: (data['epub_path'] as String?) ?? '',
        chapterCount: data['chapter_count'] as int?,
        startedAt: data['created_at'] as String?,
      );

      if (!mounted) return;
      await showSaveCopySheet(context, book);
    } catch (error) {
      debugPrint('OPEN SAVE COPY ERROR: $error');
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Could not open that book.')),
      );
    }
  }

  Future<void> openComment(AppNotification n) async {
    final online = await NetworkGuard.ensureOnline(context);
    if (!online || !mounted) return;

    final row = raw['${n.id}'] ?? {};
    final bookId = row['book_id'] as String?;
    final threadId = row['thread_id'] as String?;
    if (bookId == null || threadId == null) return;

    try {
      final data = await supabase_client
          .from('bookclub_books')
          .select()
          .eq('id', bookId)
          .maybeSingle();
      if (data == null) throw Exception('book not found');

      final book = Book(
        path: '',
        title: data['title'] as String,
        author: data['author'] as String,
        coverPath: null,
        id: data['id'] as String,
        bookclubId: data['bookclub_id'] as String,
        coverUrl: data['cover_url'] as String?,
        epubPath: data['epub_path'] as String,
        chapterCount: data['chapter_count'] as int?,
        startedAt: data['created_at'] as String?,
      );

      await _service.markAsRead(n.id);
      if (!mounted) return;
      await Navigator.push(
        context,
        MaterialPageRoute(
          builder: (_) => EpubReaderPage(book: book, openThreadId: threadId),
        ),
      );
      if (mounted) load(); // progress may have changed, so re-check locks
    } catch (error) {
      debugPrint('OPEN COMMENT ERROR: $error');
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Could not open that comment.')),
      );
    }
  }

  String ago(DateTime date) {
    final diff = DateTime.now().difference(date.toLocal());
    if (diff.inMinutes < 1) return 'now';
    if (diff.inMinutes < 60) return '${diff.inMinutes} min';
    if (diff.inHours < 24) return '${diff.inHours} hrs';
    return '${diff.inDays} d';
  }

  Future<void> deleteOne(AppNotification n) async {
    setState(() => items.removeWhere((x) => x.id == n.id));
    try {
      final deleted = await supabase_client
          .from('notifications')
          .delete()
          .eq('id', n.id)
          .select();
      if (deleted.isEmpty) throw Exception('not deleted (policy?)');
    } catch (e) {
      debugPrint('DELETE NOTIFICATION ERROR: $e');
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Could not delete the notification.')),
      );
      load();
    }
  }

  // Future<void> deleteOne(AppNotification n) async {
  //   setState(() => items.removeWhere((x) => x.id == n.id)); // Dismissible needs it gone now
  //   try {
  //     final deleted = await supabase_client
  //         .from('notifications')
  //         .delete()
  //         .eq('id', n.id)
  //         .select();
  //     if (deleted.isEmpty) throw Exception('not deleted (policy?)');
  //   } catch (e) {
  //     debugPrint('DELETE NOTIFICATION ERROR: $e');
  //     if (!mounted) return;
  //     ScaffoldMessenger.of(context).showSnackBar(
  //       const SnackBar(content: Text('Could not delete the notification.')),
  //     );
  //     load();
  //   }
  // }

  Widget cardFor(AppNotification n) {
    final isRequest = n.type == 'bookclub_join_request';
    final isApproved = n.type == 'bookclub_join_approved';
    final isComment = n.type == 'book_comment' || n.type == 'book_reply';

    if (n.type == 'book_completed') {
      return NotificationCard(
        title: n.title,
        paragraph: n.body,
        time: ago(n.createdAt),
        firstAction: 'See the book',
        onFirstAction: () => openPastBook(n),
      );
    }

    if (n.type == 'book_save_reminder') {
      return NotificationCard(
        title: n.title,
        paragraph: n.body,
        time: ago(n.createdAt),
        firstAction: 'Save a copy',
        onFirstAction: () => openSaveCopy(n),
      );
    }

    if (isComment) {
      final row = raw['${n.id}'] ?? {};
      final pos = (row['book_position'] as num?)?.toDouble();
      final mine = progress[row['book_id']] ?? 0.0;
      final locked = pos != null && pos > mine + 0.0005;

      if (locked) {
        return NotificationCard(
          title: n.title,
          paragraph:
              'Hidden to avoid spoilers. You haven\'t reached this part of the book yet. It will unlock as you read.',
          time: ago(n.createdAt),
        );
      }

      final text = (row['comment_text'] as String?) ?? '';
      final quote = (row['quote'] as String?) ?? '';
      return NotificationCard(
        title: n.title,
        quote: quote.isEmpty ? null : quote,
        paragraph: text,
        time: ago(n.createdAt),
        firstAction: 'View in book',
        onFirstAction: () => openComment(n),
      );
    }

    if (n.type == 'bookclub_invite' && !n.isRead) {
      final inviteId = (raw['${n.id}'] ?? {})['invite_id'] as String?;
      if (inviteId != null) {
        return NotificationCard(
          title: n.title,
          paragraph: n.body,
          time: ago(n.createdAt),
          approveLabel: 'Accept',
          denyLabel: 'Decline',
          onApprove: () => respondInvite(inviteId, true, n),
          onDeny: () => respondInvite(inviteId, false, n),
        );
      }
    }

    // someone added me to their bookclub: I'm in already, and can stay or leave
    if (n.type == 'bookclub_added' && !n.isRead && n.bookclubId != null) {
      return NotificationCard(
        title: n.title,
        paragraph: n.body,
        time: ago(n.createdAt),
        firstAction: 'View Bookclub',
        onFirstAction: () => openClub(n.bookclubId!),
        approveLabel: 'Stay',
        denyLabel: 'Leave',
        onApprove: () => stayInClub(n),
        onDeny: () => confirmLeaveClub(n),
      );
    }

    if (isRequest && !n.isRead) {
      final r = n.joinRequestId == null ? null : requestsById[n.joinRequestId!];

      if (r != null) {
        return JoinRequestCard(
          username: (r['username'] as String?) ?? 'Someone',
          avatarUrl: r['avatar_url'] as String?,
          bookclubName: (r['bookclub_name'] as String?) ?? 'your bookclub',
          message: r['message'] as String?,
          time: ago(n.createdAt),
          busy: busyRequestId == n.joinRequestId,
          onApprove: () => review(n, true),
          onDeny: () => review(n, false),
          onProfileTap: () => Navigator.push(
            context,
            MaterialPageRoute(
              builder: (_) => PublicProfilePage(userId: r['requester_id']),
            ),
          ),
          onViewPending: n.bookclubId == null
            ? null
            : () async {
                await Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => PendingRequestsPage(bookclubId: n.bookclubId!),
                  ),
                );
                if (mounted) load();
              },
        );
      }
    }

    // everything else: plain text, no approve/deny buttons
    // return NotificationCard(
    //   title: n.title,
    //   paragraph: n.body,
    //   time: ago(n.createdAt),
    //   firstAction: isApproved && n.bookclubId != null ? 'View Bookclub' : null,
    //   onFirstAction: isApproved && n.bookclubId != null
    //       ? () => openBookclub(n.bookclubId!)
    //       : null,
    // );

    // final canOpenClub = n.bookclubId != null &&
    //   (isApproved || n.type == 'bookclub_invite' || n.type == 'bookclub_book_added');

    // notifications about a person (they left / were removed): their picture, opens their profile
    const personTypes = {
      'bookclub_member_left',
      'bookclub_member_removed',
      'bookclub_member_joined',
    };
    final senderId = (raw['${n.id}'] ?? {})['sender_id'] as String?;

    if (personTypes.contains(n.type) && senderId != null) {
      return ActivityCard(
        title: n.title,
        body: n.body,
        time: ago(n.createdAt),
        imageUrl: profilesById[senderId]?['avatar_url'] as String?,
        onTap: () => Navigator.push(
          context,
          MaterialPageRoute(builder: (_) => PublicProfilePage(userId: senderId)),
        ),
      );
    }

    // notifications about a bookclub: club picture, opens the club
    if (n.bookclubId != null) {
      final yearEnd = switch (n.type) {
        'yearend_voting_open' => 'Vote Now',
        'yearend_premiere' => 'Watch the Recap',
        _ => null,
      };
      if (yearEnd != null) {
        return ActivityCard(
          title: n.title,
          body: n.body,
          time: ago(n.createdAt),
          isClub: true,
          imageUrl: clubsById[n.bookclubId!]?['image_url'] as String?,
          actionLabel: yearEnd,
          onTap: () => Navigator.push(
            context,
            MaterialPageRoute(
                builder: (_) => YearEndPage(clubId: n.bookclubId!)),
          ),
        );
      }
      final showAction = isApproved ||
          n.type == 'bookclub_invite' ||
          n.type == 'bookclub_book_added';
      return ActivityCard(
        title: n.title,
        body: n.body,
        time: ago(n.createdAt),
        isClub: true,
        imageUrl: clubsById[n.bookclubId!]?['image_url'] as String?,
        actionLabel: showAction ? 'View Bookclub' : null,
        onTap: () => openClub(n.bookclubId!),
      );
    }

    // profile updates, app updates: plain card
    return NotificationCard(
      title: n.title,
      paragraph: n.body,
      time: ago(n.createdAt),
    );

    // return NotificationCard(
    //   title: n.title,
    //   paragraph: n.body,
    //   time: ago(n.createdAt),
    //   firstAction: canOpenClub ? 'View Bookclub' : null,
    //   onFirstAction: canOpenClub ? () => openBookclub(n.bookclubId!) : null,
    // );
  }

  Future<void> stayInClub(AppNotification n) async {
    try {
      await _service.markAsRead(n.id); // the card loses its buttons
      await load();
    } catch (e) {
      debugPrint('STAY IN CLUB ERROR: $e');
    }
  }

  void confirmLeaveClub(AppNotification n) {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (sheetContext) => BookclubLeavePopup(
        question: 'Are you sure you wanna leave this bookclub?',
        firstButtonText: 'Leave Bookclub',
        secondButtonText: 'Stay in Bookclub',
        imageUrl: clubsById[n.bookclubId!]?['image_url'] as String?,
        firstButtonOnPressed: () {
          Navigator.pop(sheetContext);
          leaveClub(n);
        },
        secondButtonOnPressed: () {
          Navigator.pop(sheetContext);
          stayInClub(n);
        },
      ),
    );
  }

  Future<void> leaveClub(AppNotification n) async {
    if (busyRequestId != null) return;
    final online = await NetworkGuard.ensureOnline(context);
    if (!online || !mounted) return;

    setState(() => busyRequestId = n.id);
    try {
      await BookclubService.leave(n.bookclubId!);
      await _service.markAsRead(n.id);
      await load();
    } catch (e) {
      debugPrint('LEAVE CLUB ERROR: $e');
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Could not leave the bookclub.')),
      );
    } finally {
      if (mounted) setState(() => busyRequestId = null);
    }
  }

  Future<void> respondInvite(String inviteId, bool accept, AppNotification n) async {
    if (busyRequestId != null) return;
    final online = await NetworkGuard.ensureOnline(context);
    if (!online || !mounted) return;

    setState(() => busyRequestId = inviteId);
    try {
      await supabase_client.rpc('respond_to_bookclub_invite',
          params: {'p_invite_id': inviteId, 'p_accept': accept});
      await load();
      // if (accept && n.bookclubId != null && mounted) openBookclub(n.bookclubId!);
      if (accept && n.bookclubId != null && mounted) openClub(n.bookclubId!);
    } catch (e) {
      debugPrint('INVITE RESPONSE ERROR: $e');
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Could not answer the invitation.')),
      );
    } finally {
      if (mounted) setState(() => busyRequestId = null);
    }
  }

  // Widget cardFor(AppNotification n) {
  //   final isRequest = n.type == 'bookclub_join_request';
  //   final isApproved = n.type == 'bookclub_join_approved';

  //   return NotificationCard(
  //     title: n.title,
  //     paragraph: n.body,
  //     time: ago(n.createdAt),
  //     firstAction: isApproved && n.bookclubId != null ? 'View Bookclub' : null,
  //     onFirstAction: isApproved && n.bookclubId != null
  //         ? () => openBookclub(n.bookclubId!)
  //         : null,
  //     onApprove: isRequest && !n.isRead ? () => review(n, true) : null,
  //     onDeny: isRequest && !n.isRead ? () => review(n, false) : null,
  //   );
  // }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: context.colors.page,
      body: Stack(
        children: [
          SafeArea(
            child: isLoading
                ? const Center(child: CircularProgressIndicator())
                : items.isEmpty
                    ? Center(
                        child: Padding(
                          padding: const EdgeInsets.only(
                              right: 50, left: 50, top: 250),
                          child: EmptyState(
                            message: "You’re all caught up",
                            imageURL:
                                'assets/empty_states/No_notification_empty_state.png',
                          ),
                        ),
                      )
                    : RefreshIndicator(
                        onRefresh: load,
                        child: ListView(
                          // bottom padding raised so the last card scrolls above the button
                          padding: const EdgeInsets.only(top: 90, bottom: 120),
                          children: [
                            for (final n in items) ...[
                              // cardFor(n),
                              Dismissible(
                                key: ValueKey(n.id),
                                direction: DismissDirection.endToStart,
                                background: Container(
                                  color: const Color(0xFFE74265),
                                  alignment: Alignment.centerRight,
                                  padding: const EdgeInsets.only(right: 30),
                                  child: const Icon(Icons.delete_outline, color: Colors.white),
                                ),
                                onDismissed: (_) => deleteOne(n),
                                child: cardFor(n),
                              ),
                              Divider(color: context.colors.divider),
                            ],
                          ],
                        ),
                      ),
          ),

          // HEADER (back button)
          GoBackHeaderTab(
            pageName: "Notifications",
            goBackLabel: "Go Back",
            onPressed: () => Navigator.pop(context),
          ),

          // floating glass "Clean up" button
          if (!isLoading && items.isNotEmpty)
            Positioned(
              bottom: 40,
              left: 0,
              right: 0,
              child: Center(
                child: GestureDetector(
                  onTap: clearAll,
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(30),
                    child: BackdropFilter(
                      filter: ImageFilter.blur(sigmaX: 12, sigmaY: 12),
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 22, vertical: 14),
                        decoration: BoxDecoration(
                          color: context.colors.card.withOpacity(0.55),
                          borderRadius: BorderRadius.circular(30),
                          border:
                              Border.all(color: context.colors.card.withOpacity(0.7)),
                          boxShadow: [
                            BoxShadow(
                              color: Colors.black.withOpacity(0.08),
                              blurRadius: 16,
                              offset: const Offset(0, 4),
                            ),
                          ],
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(Icons.delete_sweep_outlined,
                                color: context.colors.accent, size: 20),
                            const SizedBox(width: 8),
                            Text(
                              'Clean up',
                              style: GoogleFonts.figtree(
                                color: context.colors.accent,
                                fontWeight: FontWeight.w600,
                                fontSize: 15,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class NotificationCard extends StatelessWidget {
  final String title;
  final String paragraph;
  final String time;
  final String? quote;
  final String? firstAction;
  final VoidCallback? onFirstAction;
  final VoidCallback? onApprove;
  final VoidCallback? onDeny;
  final String approveLabel;
  final String denyLabel;

  const NotificationCard({
    super.key,
    required this.title,
    required this.paragraph,
    required this.time,
    this.quote,
    this.firstAction,
    this.onFirstAction,
    this.onApprove,
    this.onDeny,
    this.approveLabel = 'Approve',
    this.denyLabel = 'Deny',
  });

  @override
  Widget build(BuildContext context) {
    final pink =
        GoogleFonts.figtree(fontSize: 14, color: context.colors.accent);

    return Padding(
      padding: const EdgeInsets.only(top: 5, bottom: 5, right: 30, left: 30),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Expanded(
                child: Text(title, style: GoogleFonts.breeSerif(fontSize: 14)),
              ),
              const SizedBox(width: 8),
              Text(
                time,
                style: GoogleFonts.figtree(
                  fontSize: 12,
                  color: context.colors.textFaint,
                ),
              ),
            ],
          ),

          // the passage that was commented on
          if (quote != null) ...[
            const SizedBox(height: 8),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: const Color(0xFFE74265).withOpacity(0.08),
                borderRadius: BorderRadius.circular(8),
                border: Border(
                  left: BorderSide(color: context.colors.accent, width: 3),
                ),
              ),
              child: Text(
                quote!,
                maxLines: 3,
                overflow: TextOverflow.ellipsis,
                style: GoogleFonts.breeSerif(fontSize: 12, height: 1.35),
              ),
            ),
          ],

          const SizedBox(height: 4),
          Text(
            paragraph,
            style: GoogleFonts.figtree(
              fontSize: 12,
              color: context.colors.textFaint,
            ),
          ),
          const SizedBox(height: 12),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              if (firstAction != null)
                GestureDetector(
                  onTap: onFirstAction,
                  child: Text(firstAction!, style: pink),
                )
              else
                const SizedBox(),
              if (onApprove != null || onDeny != null)
                Row(
                  children: [
                    GestureDetector(
                      onTap: onApprove,
                      child: Text(approveLabel, style: pink.copyWith(fontWeight: FontWeight.bold)),
                      // child: Text('Approve',
                      //     style: pink.copyWith(fontWeight: FontWeight.bold)),
                    ),
                    const SizedBox(width: 15),
                    GestureDetector(
                      onTap: onDeny,
                      child: Text(denyLabel, style: pink),
                      // child: Text('Deny', style: pink),
                    ),
                  ],
                ),
            ],
          ),
        ],
      ),
    );
  }
}