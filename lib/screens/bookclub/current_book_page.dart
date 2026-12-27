import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:deer_bookclub_app/models/book.dart';
import 'package:deer_bookclub_app/services/network_guard.dart';
import 'current_book_settings_page.dart';
import 'package:deer_bookclub_app/widgets/headers/go_back_header_tab.dart';
import 'package:deer_bookclub_app/widgets/tiles/stat_item.dart';
import 'package:deer_bookclub_app/widgets/cards/continue_reading_card.dart';
import 'package:deer_bookclub_app/widgets/headers/footer.dart';
import 'package:deer_bookclub_app/widgets/cards/members_reading_card.dart';
import 'package:deer_bookclub_app/services/format_date.dart';
import 'package:deer_bookclub_app/services/open_profile.dart';
import 'package:deer_bookclub_app/screens/epub/epub_reader_page.dart';
import 'completion/book_completion_service.dart';
import 'package:deer_bookclub_app/widgets/avatars/user_avatar.dart';
import 'package:deer_bookclub_app/services/image_cache.dart';

class CurrentBookPage extends StatefulWidget {
  final String bookclubId;
  final Book currentBook;

  const CurrentBookPage({
    super.key,
    required this.bookclubId,
    required this.currentBook,
  });

  @override
  State<CurrentBookPage> createState() => _CurrentBookState();
}

class _CurrentBookState extends State<CurrentBookPage> {
  final _supabase = Supabase.instance.client;

  List<Map<String, dynamic>> members = [];
  bool isLoadingMembers = true;

  @override
  void initState() {
    super.initState();
    _loadMembers();
  }

  // ================================================================
  // LOAD MEMBERS + THEIR PROGRESS ON THIS BOOK
  // ================================================================

  Future<void> _loadMembers() async {
    try {
      // 1. Active members of this bookclub, and at the same time everyone's
      // progress on THIS book (members with no row = 0%)
      final (memberRows, progressRows) = await (
        _supabase
            .from('bookclub_members')
            .select('user_id, role, joined_at')
            .eq('bookclub_id', widget.bookclubId)
            .eq('status', 'active')
            .order('joined_at', ascending: true)
            .then(List<Map<String, dynamic>>.from),
        _supabase
            .from('bookclub_book_progress')
            .select('user_id, progress')
            .eq('bookclub_book_id', widget.currentBook.id!)
            .then(List<Map<String, dynamic>>.from),
      ).wait;

      if (memberRows.isEmpty) {
        if (!mounted) return;
        setState(() {
          members = [];
          isLoadingMembers = false;
        });
        return;
      }

      final userIds = memberRows.map((m) => m['user_id'] as String).toList();

      // 2. Their profiles (username + avatar)
      final profileRows = List<Map<String, dynamic>>.from(
        await _supabase
            .from('profiles')
            .select('id, username, avatar_url')
            .inFilter('id', userIds),
      );

      final profilesById = {for (final p in profileRows) p['id']: p};
      final progressByUser = {
        for (final p in progressRows)
          p['user_id']: (p['progress'] as num).toDouble(),
      };

      final combined = memberRows.map((m) {
        final profile = profilesById[m['user_id']];
        return {
          ...m,
          'username': profile?['username'] ?? 'Unknown User',
          'avatar_url': profile?['avatar_url'],
          'progress': progressByUser[m['user_id']] ?? 0.0,
        };
      }).toList();

      // Owner first, then admins, then members; ties go to whoever is furthest along

      // furthest along first; ties are sorted by name
      combined.sort((a, b) {
        final byProgress =
            (b['progress'] as double).compareTo(a['progress'] as double);
        if (byProgress != 0) return byProgress;
        return (a['username'] as String)
            .toLowerCase()
            .compareTo((b['username'] as String).toLowerCase());
      });
      // int rank(String role) => role == 'owner' ? 0 : (role == 'admin' ? 1 : 2);
      // combined.sort((a, b) {
      //   final r = rank(a['role']).compareTo(rank(b['role']));
      //   if (r != 0) return r;
      //   return (b['progress'] as double).compareTo(a['progress'] as double);
      // });

      if (!mounted) return;
      setState(() {
        members = combined;
        isLoadingMembers = false;
      });
    } catch (e) {
      debugPrint('ERROR LOADING BOOK MEMBERS: $e');
      if (!mounted) return;
      setState(() => isLoadingMembers = false);
    }
  }

  /// The signed-in user's own row (used for the "continue reading" card)
  Map<String, dynamic>? get _myRow {
    final me = _supabase.auth.currentUser?.id;
    for (final m in members) {
      if (m['user_id'] == me) return m;
    }
    return null;
  }

  Future<void> _openReader() async {
    await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => EpubReaderPage(book: widget.currentBook),
      ),
    );

    // coming back from the reader: refresh everyone's progress bars
    if (mounted) _loadMembers();
  }

  bool get _isAdmin {
    final role = _myRow?['role'];
    return role == 'owner' || role == 'admin';
  }

  Future<bool> _confirm(String title, String text, String yes) async {
    return await showDialog<bool>(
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
                child: Text(yes,
                    style: const TextStyle(color: Color(0xFFE74265))),
              ),
            ],
          ),
        ) ??
        false;
  }

  Future<void> _dnf() async {
    final ok = await _confirm(
      'Stop reading this book?',
      'You will be counted as "did not finish". If you read further later, this is cancelled. If everyone else is done, this closes the book.',
      'DNF',
    );
    if (!ok || !mounted) return;
    final online = await NetworkGuard.ensureOnline(context,
        message: 'You\'re not connected to the internet.');
    if (!online || !mounted) return;
    try {
      await BookCompletionService.markDnf(widget.currentBook.id!);
      await _afterChange();
    } catch (e) {
      debugPrint('DNF ERROR: $e');
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Could not update.')),
      );
    }
  }

  Future<void> _forceComplete() async {
    final ok = await _confirm(
      'Finish this book for everyone?',
      'Readers who have not finished are counted as unfinished. This cannot be undone.',
      'Finish',
    );
    if (!ok || !mounted) return;
    final online = await NetworkGuard.ensureOnline(context,
        message: 'You\'re not connected to the internet.');
    if (!online || !mounted) return;
    try {
      await BookCompletionService.forceComplete(widget.currentBook.id!);
      await _afterChange();
    } catch (e) {
      debugPrint('FORCE COMPLETE ERROR: $e');
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Could not finish the book.')),
      );
    }
  }

  Future<void> _afterChange() async {
    await _loadMembers();
    final status =
        await BookCompletionService.bookStatus(widget.currentBook.id!);
    // if the book just closed, go back so the shelf and prompts take over
    if (mounted && status == 'completed') Navigator.pop(context, 'updated');
  }

  // ================================================================
  // BOOK COVER
  // ================================================================

  Widget _buildBookCover() {
    final coverPath = widget.currentBook.coverPath;
    final coverUrl = widget.currentBook.coverUrl;

    if (coverPath != null && File(coverPath).existsSync()) {
      return Image.file(
        File(coverPath),
        fit: BoxFit.cover,
        errorBuilder: (context, error, stackTrace) =>
            _buildRemoteCover(coverUrl),
      );
    }

    return _buildRemoteCover(coverUrl);
  }

  Widget _buildRemoteCover(String? coverUrl) {
    if (coverUrl == null || coverUrl.isEmpty) {
      return Image.asset('assets/bookplaceholder.png', fit: BoxFit.cover);
    }

    return Image(
      image: netImage(coverUrl, width: kCoverWidth),
      fit: BoxFit.cover,
      loadingBuilder: (context, child, loadingProgress) {
        if (loadingProgress == null) return child;
        return const Center(child: CircularProgressIndicator());
      },
      errorBuilder: (context, error, stackTrace) =>
          Image.asset('assets/bookplaceholder.png', fit: BoxFit.cover),
    );
  }

  // ================================================================
  // BUILD
  // ================================================================

  @override
  Widget build(BuildContext context) {
    final me = _supabase.auth.currentUser?.id;
    final myRow = _myRow;
    final otherMembers = members.where((m) => m['user_id'] != me).toList();

    return Scaffold(
      backgroundColor: Colors.white,
      body: Stack(
        children: [
          SafeArea(
            child: RefreshIndicator(
              onRefresh: _loadMembers,
              child: SingleChildScrollView(
                physics: const AlwaysScrollableScrollPhysics(),
                padding: const EdgeInsets.only(
                  top: 70,
                  left: 24,
                  right: 24,
                  bottom: 140,
                ),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    const SizedBox(height: 20),
                    
                    // Cover (tap to read)
                    GestureDetector(
                      onTap: _openReader,
                      child: Stack(
                        children: [
                          Container(
                            width: 180,
                            height: 270,
                            decoration: BoxDecoration(
                              borderRadius: BorderRadius.circular(12),
                            ),
                            clipBehavior: Clip.antiAlias,
                            child: _buildBookCover(),
                          ),
                          Positioned(
                            right: 10,
                            bottom: 10,
                            child: Container(
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 10, vertical: 6),
                              decoration: BoxDecoration(
                                color: const Color(0xFFE74265),
                                borderRadius: BorderRadius.circular(20),
                              ),
                              child: const Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Icon(Icons.menu_book_rounded,
                                      color: Colors.white, size: 15),
                                  SizedBox(width: 5),
                                  Text(
                                    'Read',
                                    style: TextStyle(
                                      color: Colors.white,
                                      fontSize: 12,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    // Container(
                    //   width: 180,
                    //   height: 270,
                    //   decoration: BoxDecoration(
                    //     borderRadius: BorderRadius.circular(12),
                    //   ),
                    //   clipBehavior: Clip.antiAlias,
                    //   child: _buildBookCover(),
                    // ),
                    const SizedBox(height: 20),
                    if (myRow != null)
                      Padding(
                        padding: const EdgeInsets.only(top: 10),
                        child: Text(
                          'Progress can\'t be undone. If you skip ahead, that part counts as read and its comments will unlock.',
                          textAlign: TextAlign.center,
                          style: const TextStyle(
                            fontSize: 11,
                            color: Color(0xFFA2A2A2),
                          ),
                        ),
                      ),
                    const SizedBox(height: 20),

                    // Stats
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                      crossAxisAlignment: CrossAxisAlignment.center,
                      children: [
                        StatItem(
                          icon: "assets/svgs/chapter-icon.svg",
                          number: widget.currentBook.chapterCount.toString(),
                          label: "Chapters",
                        ),
                        StatItem(
                          icon: "assets/svgs/pages-icon.svg",
                          number: "400",
                          label: "Pages",
                        ),
                        StatItem(
                          number: formatDate(widget.currentBook.startedAt),
                          label: "Started",
                        ),
                      ],
                    ),

                    const SizedBox(height: 30),

                    // Your reading progress
                    if (myRow != null)
                      ContinueReadingCard(
                        username: myRow['username'],
                        avatarImage:
                            AvatarRef.displayValue(myRow['avatar_url'] as String?) ?? "assets/pfp.png",
                        progress: myRow['progress'],
                      ),

                    const SizedBox(height: 30),

                    // Everyone else's progress
                    if (isLoadingMembers)
                      const Padding(
                        padding: EdgeInsets.all(20),
                        child: CircularProgressIndicator(),
                      )
                    else
                      for (final m in otherMembers) ...[
                        const SizedBox(height: 10),
                        MemberReadingCard(
                          avatarImage:
                              AvatarRef.displayValue(m['avatar_url'] as String?) ?? "assets/pfp.png",
                          username: m['username'],
                          progress: m['progress'],
                          badge: m['role'] == 'owner',
                          onProfileTap: () => openProfile(context, m['user_id'] as String?),
                        ),
                        const SizedBox(height: 10),
                        Divider(color: Colors.black.withOpacity(0.05)),
                      ],

                    Footer(
                      description:
                          "Not finishing this one? You'll be counted as DNF, and you can change your mind by reading on.",
                      link: "DNF Book",
                      onTap: _dnf,
                      spacing: 0,
                    ),
                    if (_isAdmin) ...[
                      Divider(
                        color:
                            Colors.black.withOpacity(0.1),
                      ),
                      const SizedBox(height: 0),
                      Footer(
                        description:
                            "Finish this book for everyone now. Readers who haven't finished are counted as unfinished.",
                        link: "Mark book as Finished",
                        onTap: _forceComplete,
                        spacing: 0,
                      ),
                    ],
                  ],
                ),
              ),
            ),
          ),

          // HEADER
          GoBackHeaderTab(
            pageName: "Current Book",
            goBackLabel: "Go Back",
            onPressed: () {
              Navigator.pop(context);
            },
            icon: 'assets/svgs/edit_pen.svg',
            onIconPressed: () async {
              final result = await Navigator.push<String>(
                context,
                MaterialPageRoute(
                  builder: (context) => CurrentBookSettingsPage(
                    bookclubId: widget.bookclubId,
                    bookclubBookId: widget.currentBook.id!,
                    currentBook: widget.currentBook,
                  ),
                ),
              );

              if (!context.mounted) return;

              // 'deleted' or 'updated': go back so the details page can react
              if (result == 'deleted' || result == 'updated') {
                Navigator.pop(context, result);
              }
              // final online = await NetworkGuard.ensureOnline(
              //   context,
              //   message: 'You\'re not connected to the internet.',
              // );

              // if (!online || !context.mounted) {
              //   return;
              // }

              // final bookWasDeleted = await Navigator.push<bool>(
              //   context,
              //   MaterialPageRoute(
              //     builder: (context) => CurrentBookSettingsPage(
              //       bookclubId: widget.bookclubId,
              //       bookclubBookId: widget.currentBook.id!,
              //       currentBook: widget.currentBook,
              //     ),
              //   ),
              // );

              // if (!context.mounted) return;

              // if (bookWasDeleted == true) {
              //   Navigator.pop(context, true);
              // }
            },
          ),
        ],
      ),
    );
  }
}