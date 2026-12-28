import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:share_plus/share_plus.dart';
import 'package:url_launcher/url_launcher.dart';

import 'package:deer_bookclub_app/models/profile_models.dart';
import 'package:deer_bookclub_app/screens/profile/profile_controller.dart';
import 'package:deer_bookclub_app/services/format_date.dart';
import 'package:deer_bookclub_app/widgets/avatars/user_avatar.dart';
import 'package:deer_bookclub_app/widgets/goodreads/gr_widgets.dart' show prettyDate;
import 'package:deer_bookclub_app/widgets/popups/bookclub_join_popup.dart';
import 'package:deer_bookclub_app/widgets/popups/report_sheet.dart';
import 'package:deer_bookclub_app/services/safety_service.dart';
import 'package:deer_bookclub_app/widgets/profile/profile_tiles.dart';
import 'package:deer_bookclub_app/widgets/theme/brand_colors.dart';
import 'package:deer_bookclub_app/services/image_cache.dart';

/// TikTok-style profile: avatar, name, stats, buttons, bio, then icon tabs
/// (Read / Bookclubs / Reading) with swipeable edge-to-edge grids.
///
/// Used by the Account page, public profiles and deep links, so they all look
/// and feel the same.
class ProfileView extends StatefulWidget {
  final ProfileController controller;

  /// Space for the overlay header (Go Back ...) at the top.
  final double topInset;

  /// Space for the bottom navbar, if the page has one.
  final double bottomInset;

  /// "Edit profile" and "+ Add bio" (own profile only). null = hidden.
  final VoidCallback? onEditProfile;

  const ProfileView({
    super.key,
    required this.controller,
    this.topInset = 96,
    this.bottomInset = 24,
    this.onEditProfile,
  });

  @override
  State<ProfileView> createState() => _ProfileViewState();
}

class _ProfileViewState extends State<ProfileView>
    with TickerProviderStateMixin {
  static const _grid = SliverGridDelegateWithFixedCrossAxisCount(
    crossAxisCount: 3,
    mainAxisSpacing: 2,
    crossAxisSpacing: 2,
    childAspectRatio: 0.68,
  );

  late final TabController _tabs = TabController(length: 3, vsync: this);
  late final AnimationController _pulse = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 900),
  );
  int _precached = 0;

  ProfileController get c => widget.controller;

  @override
  void initState() {
    super.initState();
    if (c.loading) _pulse.repeat(reverse: true);
    c.addListener(_onChange);
  }

  @override
  void dispose() {
    c.removeListener(_onChange);
    _tabs.dispose();
    _pulse.dispose();
    super.dispose();
  }

  void _onChange() {
    if (!c.loading && _pulse.isAnimating) _pulse.stop();
    // warm the first covers so the grid is already painted when it appears
    if (c.read.length != _precached && mounted) {
      _precached = c.read.length;
      for (final b in c.read.take(12)) {
        final u = b.coverUrl;
        if (u == null || u.isEmpty) continue;
        precacheImage(
          netImage(u, width: kTileDecodeWidth),
          context,
          onError: (_, __) {},
        );
      }
    }
  }

  // ───────────────────────── actions ─────────────────────────

  Future<void> _share() async {
    final name = (c.profile?['username'] as String?) ?? '';
    await Share.share(
        'Check out @$name on Deer Bookclub: https://deerbookclub.com/user/${c.userId}');
  }

  Future<void> _openGoodreads(String url) async {
    try {
      await launchUrl(Uri.parse(url), mode: LaunchMode.externalApplication);
    } catch (e) {
      debugPrint('Could not open Goodreads: $e');
    }
  }

  Future<void> _reportOrBlock() async {
    await showSafetyMenu(
      context,
      kind: ReportKind.user,
      id: c.userId,
      userId: c.userId,
      username: c.profile?['username'] as String?,
    );
  }

  Future<void> _unblock() async {
    try {
      await SafetyService.unblock(c.userId);
    } catch (e) {
      debugPrint('UNBLOCK ERROR: $e');
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Couldn\'t unblock them. Please try again.')),
      );
    }
  }

  void _openBook(ProfileBook b) {
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: Colors.white,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(26)),
      ),
      builder: (_) => _BookSheet(book: b),
    );
  }

  // ───────────────────────── header ─────────────────────────

  Widget _stat(String value, String label) => SizedBox(
        width: 96,
        child: Column(
          children: [
            Text(value, style: GoogleFonts.breeSerif(fontSize: 18)),
            const SizedBox(height: 1),
            Text(label,
                style: GoogleFonts.figtree(fontSize: 13, color: kHintGrey)),
          ],
        ),
      );

  Widget _divider() =>
      Container(width: 1, height: 22, color: const Color(0xFFE2E4E8));

  Widget _pill(String label, VoidCallback onTap) => Expanded(
        child: Material(
          color: kSoftGrey,
          borderRadius: BorderRadius.circular(9),
          child: InkWell(
            borderRadius: BorderRadius.circular(9),
            onTap: onTap,
            child: SizedBox(
              height: 42,
              child: Center(
                child: Text(label,
                    style: GoogleFonts.figtree(
                        fontSize: 14.5, fontWeight: FontWeight.w600)),
              ),
            ),
          ),
        ),
      );

  Widget _header() {
    final p = c.profile ?? const <String, dynamic>{};
    final username = (p['username'] as String?) ?? '';
    final bio = ((p['bio'] as String?) ?? '').trim();
    final goodreads = (p['goodreads_url'] as String?) ?? '';
    final edit = widget.onEditProfile;
    final showEdit = c.isMe && edit != null;

    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 14, 20, 14),
      child: Column(
        children: [
          Container(
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.10),
                  blurRadius: 12,
                  offset: const Offset(0, 4),
                ),
              ],
            ),
            child: UserAvatar(avatarUrl: p['avatar_url'] as String?, size: 96),
          ),
          const SizedBox(height: 12),
          Text('@$username',
              style: GoogleFonts.breeSerif(fontSize: 18, color: Colors.black)),
          const SizedBox(height: 14),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              _stat('${c.read.length}', 'Read'),
              _divider(),
              _stat('${c.clubs.length}', 'Bookclubs'),
              _divider(),
              _stat(formatDate(p['created_at'] as String?), 'Joined'),
            ],
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              if (showEdit) ...[
                _pill('Edit profile', edit!),
                const SizedBox(width: 8),
              ],
              _pill('Share profile', _share),
              if (!c.isMe) ...[
                const SizedBox(width: 8),
                Tooltip(
                  message: 'Report or block',
                  child: Material(
                    color: kSoftGrey,
                    borderRadius: BorderRadius.circular(9),
                    child: InkWell(
                      borderRadius: BorderRadius.circular(9),
                      onTap: _reportOrBlock,
                      child: const SizedBox(
                        width: 48,
                        height: 42,
                        child: Icon(Icons.more_horiz, size: 22),
                      ),
                    ),
                  ),
                ),
              ],
              if (goodreads.isNotEmpty) ...[
                const SizedBox(width: 8),
                Material(
                  color: kSoftGrey,
                  borderRadius: BorderRadius.circular(9),
                  child: InkWell(
                    borderRadius: BorderRadius.circular(9),
                    onTap: () => _openGoodreads(goodreads),
                    child: SizedBox(
                      width: 48,
                      height: 42,
                      child: Center(
                        child: Image.asset('assets/goodreads.png', width: 22),
                      ),
                    ),
                  ),
                ),
              ],
            ],
          ),
          if (bio.isNotEmpty) ...[
            const SizedBox(height: 14),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 14),
              child: Text(
                bio,
                textAlign: TextAlign.center,
                maxLines: 3,
                overflow: TextOverflow.ellipsis,
                style: GoogleFonts.figtree(fontSize: 14, height: 1.35),
              ),
            ),
          ] else if (showEdit) ...[
            const SizedBox(height: 12),
            GestureDetector(
              onTap: edit,
              child: Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
                decoration: BoxDecoration(
                  color: kSoftGrey,
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text('+ Add bio',
                    style: GoogleFonts.figtree(
                        fontSize: 13, fontWeight: FontWeight.w600)),
              ),
            ),
          ],
        ],
      ),
    );
  }

  // ───────────────────────── tabs ─────────────────────────

  Widget _readTab() {
    final books = c.read;
    return _TabScroll(
      key: const PageStorageKey('profile-read'),
      bottomInset: widget.bottomInset,
      slivers: books.isEmpty
          ? [
              SliverFillRemaining(
                hasScrollBody: false,
                child: TabEmpty(
                  icon: Icons.menu_book_rounded,
                  text: c.isMe
                      ? 'Books you\'ve read will show up here.'
                      : 'No read books yet.',
                ),
              ),
            ]
          : [
              SliverGrid.builder(
                gridDelegate: _grid,
                itemCount: books.length,
                itemBuilder: (_, i) => BookCoverTile(
                  book: books[i],
                  onTap: () => _openBook(books[i]),
                ),
              ),
            ],
    );
  }

  Widget _clubsTab() {
    final clubs = c.clubs;
    return _TabScroll(
      key: const PageStorageKey('profile-clubs'),
      bottomInset: widget.bottomInset,
      slivers: clubs.isEmpty
          ? const [
              SliverFillRemaining(
                hasScrollBody: false,
                child: TabEmpty(
                  icon: Icons.groups_rounded,
                  text: 'No bookclubs joined yet.',
                ),
              ),
            ]
          : [
              SliverGrid.builder(
                gridDelegate: _grid,
                itemCount: clubs.length,
                itemBuilder: (_, i) => ClubTile(
                  club: clubs[i],
                  onTap: () => openBookclub(context, clubs[i].id),
                ),
              ),
            ],
    );
  }

  Widget _readingTab() {
    final books = c.reading;
    return _TabScroll(
      key: const PageStorageKey('profile-reading'),
      bottomInset: widget.bottomInset,
      slivers: books.isEmpty
          ? [
              SliverFillRemaining(
                hasScrollBody: false,
                child: TabEmpty(
                  icon: Icons.auto_stories_rounded,
                  text: c.isMe
                      ? 'The books you\'re reading with your bookclubs will show up here.'
                      : 'Not reading anything right now.',
                ),
              ),
            ]
          : [
              SliverGrid.builder(
                gridDelegate: _grid,
                itemCount: books.length,
                itemBuilder: (_, i) => ReadingTile(
                  book: books[i],
                  onTap: () => openBookclub(context, books[i].clubId),
                ),
              ),
            ],
    );
  }

  // ───────────────────────── loading / error ─────────────────────────

  Widget _skeleton() {
    return Padding(
      padding: EdgeInsets.only(top: widget.topInset),
      child: CustomScrollView(
        physics: const NeverScrollableScrollPhysics(),
        slivers: [
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(20, 14, 20, 22),
              child: Column(
                children: [
                  FadeTransition(
                    opacity: Tween<double>(begin: 0.45, end: 1).animate(_pulse),
                    child: Container(
                      width: 96,
                      height: 96,
                      decoration: const BoxDecoration(
                          color: kSoftGrey, shape: BoxShape.circle),
                    ),
                  ),
                  const SizedBox(height: 14),
                  for (final w in const [120.0, 200.0, 260.0]) ...[
                    FadeTransition(
                      opacity:
                          Tween<double>(begin: 0.45, end: 1).animate(_pulse),
                      child: Container(
                        width: w,
                        height: 14,
                        decoration: BoxDecoration(
                          color: kSoftGrey,
                          borderRadius: BorderRadius.circular(7),
                        ),
                      ),
                    ),
                    const SizedBox(height: 12),
                  ],
                ],
              ),
            ),
          ),
          SliverGrid.builder(
            gridDelegate: _grid,
            itemCount: 12,
            itemBuilder: (_, __) => SkeletonTile(pulse: _pulse),
          ),
        ],
      ),
    );
  }

  Widget _message(String text,
      {VoidCallback? retry, String action = 'Try again'}) {
    return Padding(
      padding: EdgeInsets.only(top: widget.topInset),
      child: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(text, style: GoogleFonts.figtree(fontSize: 15)),
            if (retry != null)
              TextButton(
                onPressed: retry,
                child: Text(action,
                    style: GoogleFonts.figtree(
                        color: kBrandPink, fontWeight: FontWeight.w600)),
              ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: Listenable.merge([c, SafetyService.blockedIds]),
      builder: (context, _) {
        if (SafetyService.blockedIds.value.contains(c.userId)) {
          return _message('You blocked this person.',
              action: 'Unblock', retry: _unblock);
        }
        if (c.loading) return _skeleton();
        if (c.notFound) return _message('Profile not found.');
        if (c.failed) {
          return _message('Couldn\'t load this profile.', retry: c.refresh);
        }

        return Padding(
          padding: EdgeInsets.only(top: widget.topInset),
          child: NestedScrollView(
            headerSliverBuilder: (context, innerBoxIsScrolled) => [
              SliverToBoxAdapter(child: _header()),
              SliverOverlapAbsorber(
                handle: NestedScrollView.sliverOverlapAbsorberHandleFor(context),
                sliver: SliverPersistentHeader(
                  pinned: true,
                  delegate: _TabsDelegate(_tabs),
                ),
              ),
            ],
            body: TabBarView(
              controller: _tabs,
              children: [_readTab(), _clubsTab(), _readingTab()],
            ),
          ),
        );
      },
    );
  }
}

/// One tab's scrolling area. Kept alive, so swiping between tabs is instant
/// and each tab remembers where you were.
class _TabScroll extends StatefulWidget {
  final List<Widget> slivers;
  final double bottomInset;
  const _TabScroll({super.key, required this.slivers, required this.bottomInset});

  @override
  State<_TabScroll> createState() => _TabScrollState();
}

class _TabScrollState extends State<_TabScroll>
    with AutomaticKeepAliveClientMixin {
  @override
  bool get wantKeepAlive => true;

  @override
  Widget build(BuildContext context) {
    super.build(context);
    return CustomScrollView(
      slivers: [
        SliverOverlapInjector(
          handle: NestedScrollView.sliverOverlapAbsorberHandleFor(context),
        ),
        ...widget.slivers,
        SliverToBoxAdapter(child: SizedBox(height: widget.bottomInset)),
      ],
    );
  }
}

class _TabsDelegate extends SliverPersistentHeaderDelegate {
  final TabController tabs;
  _TabsDelegate(this.tabs);

  static const double _h = 46;

  @override
  double get minExtent => _h;
  @override
  double get maxExtent => _h;

  @override
  Widget build(
      BuildContext context, double shrinkOffset, bool overlapsContent) {
    return DecoratedBox(
      decoration: const BoxDecoration(
        color: Colors.white,
        border: Border(bottom: BorderSide(color: kFieldBorder)),
      ),
      child: TabBar(
        controller: tabs,
        indicatorColor: Colors.black,
        indicatorWeight: 2,
        indicatorSize: TabBarIndicatorSize.label,
        labelColor: Colors.black,
        unselectedLabelColor: const Color(0xFFA9ADB3),
        dividerColor: Colors.transparent,
        splashFactory: NoSplash.splashFactory,
        tabs: const [
          Tab(icon: Icon(Icons.menu_book_rounded, size: 24)),
          Tab(icon: Icon(Icons.groups_rounded, size: 26)),
          Tab(icon: Icon(Icons.auto_stories_rounded, size: 24)),
        ],
      ),
    );
  }

  @override
  bool shouldRebuild(covariant _TabsDelegate old) => old.tabs != tabs;
}

/// Details of one read book.
class _BookSheet extends StatelessWidget {
  final ProfileBook book;
  const _BookSheet({required this.book});

  @override
  Widget build(BuildContext context) {
    final bottom = MediaQuery.paddingOf(context).bottom;
    final url = book.coverUrl;
    final rating = book.rating;

    return Padding(
      padding: EdgeInsets.fromLTRB(22, 14, 22, 24 + bottom),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 40,
            height: 4,
            decoration: BoxDecoration(
              color: const Color(0xFFDADDE1),
              borderRadius: BorderRadius.circular(2),
            ),
          ),
          const SizedBox(height: 20),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              ClipRRect(
                borderRadius: BorderRadius.circular(8),
                child: SizedBox(
                  width: 96,
                  height: 144,
                  child: (url == null || url.isEmpty)
                      ? TitlePlaceholder(book.title)
                      : Image(image: netImage(url, width: kTileDecodeWidth),
                          fit: BoxFit.cover,
                          errorBuilder: (_, __, ___) =>
                              TitlePlaceholder(book.title)),
                ),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(book.title,
                        style:
                            GoogleFonts.breeSerif(fontSize: 19, height: 1.15)),
                    const SizedBox(height: 4),
                    Text(book.author,
                        style: GoogleFonts.figtree(
                            fontSize: 14, color: const Color(0xFF6E6E6E))),
                    const SizedBox(height: 12),
                    if (rating != null)
                      Row(
                        children: [
                          for (int i = 1; i <= 5; i++)
                            Icon(
                              i <= rating.round()
                                  ? Icons.star_rounded
                                  : Icons.star_outline_rounded,
                              size: 22,
                              color: kBrandPink,
                            ),
                        ],
                      )
                    else
                      Text('Not rated',
                          style: GoogleFonts.figtree(
                              fontSize: 13, color: kHintGrey)),
                    const SizedBox(height: 10),
                    if (book.dateRead != null)
                      Text('Read ${prettyDate(book.dateRead)}',
                          style: GoogleFonts.figtree(fontSize: 13)),
                    if (book.pages != null)
                      Text('${book.pages} pages',
                          style: GoogleFonts.figtree(
                              fontSize: 13, color: kHintGrey)),
                  ],
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
