import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:deer_bookclub_app/models/AppNotification.dart';
import 'package:deer_bookclub_app/services/network_guard.dart';
import 'package:deer_bookclub_app/widgets/headers/go_back_header_tab.dart';
import 'package:deer_bookclub_app/widgets/empty_state.dart';
import 'package:deer_bookclub_app/screens/bookclub/bookclub_details_page.dart';
import 'package:deer_bookclub_app/models/book.dart';
import 'package:deer_bookclub_app/screens/epub/epub_reader_page.dart';
import 'package:deer_bookclub_app/screens/epub/reader/saved/save_copy_sheet.dart';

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
        .order('created_at', ascending: false);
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

  List<AppNotification> items = [];
  bool isLoading = true;
  Map<String, Map<String, dynamic>> raw = {};
  Map<String, double> progress = {};

  SupabaseClient get supabase_client => Supabase.instance.client;

  @override
  void initState() {
    super.initState();
    load();
  }

  Future<void> load() async {
    try {
      final rows = await _service.fetchRows();
      final result =
          rows.map<AppNotification>((r) => AppNotification.fromMap(r)).toList();
      final bookIds = rows
          .map((r) => r['book_id'])
          .whereType<String>()
          .toSet()
          .toList();
      final prog = await _service.myProgress(bookIds);

      if (!mounted) return;
      setState(() {
        items = result;
        raw = {for (final r in rows) '${r['id']}': r};
        progress = prog;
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
    final online = await NetworkGuard.ensureOnline(context);
    if (!online || !mounted || n.joinRequestId == null) return;

    try {
      await _service.reviewJoinRequest(
        requestId: n.joinRequestId!,
        approve: approve,
      );
      await _service.markAsRead(n.id); // hides the buttons
      await load();
    } catch (error) {
      debugPrint('REVIEW ERROR: $error');
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Could not answer the request.')),
      );
    }
  }

  void openBookclub(String bookclubId) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => BookclubDetailsPage(bookclubId: bookclubId),
      ),
    );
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

  Widget cardFor(AppNotification n) {
    final isRequest = n.type == 'bookclub_join_request';
    final isApproved = n.type == 'bookclub_join_approved';
    final isComment = n.type == 'book_comment' || n.type == 'book_reply';

    if (n.type == 'book_completed') {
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

    return NotificationCard(
      title: n.title,
      paragraph: n.body,
      time: ago(n.createdAt),
      firstAction: isApproved && n.bookclubId != null ? 'View Bookclub' : null,
      onFirstAction: isApproved && n.bookclubId != null
          ? () => openBookclub(n.bookclubId!)
          : null,
      onApprove: isRequest && !n.isRead ? () => review(n, true) : null,
      onDeny: isRequest && !n.isRead ? () => review(n, false) : null,
    );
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
      backgroundColor: Colors.white,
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
                          padding: const EdgeInsets.only(top: 90, bottom: 40),
                          children: [
                            for (final n in items) ...[
                              cardFor(n),
                              const Divider(color: Color(0xFFE6E6E6)),
                            ],
                          ],
                        ),
                      ),
          ),
          GoBackHeaderTab(
            pageName: "Notifications",
            goBackLabel: "Go Back",
            onPressed: () => Navigator.pop(context),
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
  });

  @override
  Widget build(BuildContext context) {
    final pink =
        GoogleFonts.figtree(fontSize: 14, color: const Color(0xFFE74265));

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
                  color: const Color(0xFFA2A2A2),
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
                border: const Border(
                  left: BorderSide(color: Color(0xFFE74265), width: 3),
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
              color: const Color(0xFFA2A2A2),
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
                      child: Text('Approve',
                          style: pink.copyWith(fontWeight: FontWeight.bold)),
                    ),
                    const SizedBox(width: 15),
                    GestureDetector(
                      onTap: onDeny,
                      child: Text('Deny', style: pink),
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