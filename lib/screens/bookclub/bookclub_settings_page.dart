import 'package:deer_bookclub_app/services/format_date.dart';
import 'package:flutter/material.dart';
import 'package:deer_bookclub_app/widgets/layout/screen_fit.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
// import 'package:table_calendar/table_calendar.dart';
import 'package:deer_bookclub_app/widgets/headers/go_back_header_tab.dart';
import 'package:deer_bookclub_app/widgets/buttons/plus_button.dart';
import 'package:deer_bookclub_app/widgets/headers/footer.dart';
import 'package:deer_bookclub_app/widgets/cards/book_card_horizontal.dart';
import 'package:deer_bookclub_app/services/network_guard.dart';
import 'package:deer_bookclub_app/services/open_profile.dart';
import 'package:deer_bookclub_app/widgets/empty_state.dart';
import 'delete_bookclub_flow.dart';
import 'club_settings_pages.dart';
import 'package:deer_bookclub_app/services/join_request_service.dart';
import 'package:deer_bookclub_app/widgets/cards/join_request_card.dart';
import 'package:deer_bookclub_app/screens/public_profile_page.dart';
import 'package:deer_bookclub_app/widgets/avatars/user_avatar.dart';
import 'package:deer_bookclub_app/screens/year_end/setup_page.dart';
import 'package:deer_bookclub_app/models/club_draft.dart';
import 'package:deer_bookclub_app/models/discovery_options.dart';
import 'package:deer_bookclub_app/services/bookclub_service.dart';
import 'package:deer_bookclub_app/widgets/avatars/club_avatar.dart';
import 'package:deer_bookclub_app/widgets/bookclub/club_list_status.dart';
import 'package:deer_bookclub_app/widgets/settings/settings_group.dart';

/// The list of everything that can be changed about a club. Each row shows what
/// it is set to now and opens its own page.
class BookclubSettingsPage extends StatefulWidget {
  final String bookclubId;

  /// Runs after something was changed on one of the pages.
  final VoidCallback? onChanged;

  const BookclubSettingsPage({
    required this.bookclubId,
    this.onChanged,
    super.key,
  });

  @override
  State<BookclubSettingsPage> createState() => _BookclubSettingsPage();
}

class _BookclubSettingsPage extends State<BookclubSettingsPage> {
  Map<String, dynamic>? _club;
  ({int links, int books, int members})? _counts;
  int _pending = 0;
  bool _failed = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    if (_failed) setState(() => _failed = false);
    _loadCounts();
    _loadPending();
    try {
      final club = await BookclubService.loadSettings(widget.bookclubId);
      if (mounted) setState(() => _club = club);
    } catch (e) {
      debugPrint('BOOKCLUB SETTINGS LOAD ERROR: $e');
      if (mounted) setState(() => _failed = true);
    }
  }

  Future<void> _loadCounts() async {
    try {
      final counts = await BookclubService.loadCounts(widget.bookclubId);
      if (mounted) setState(() => _counts = counts);
    } catch (e) {
      debugPrint('BOOKCLUB COUNTS ERROR: $e'); // the rows just show no number
    }
  }

  Future<void> _loadPending() async {
    try {
      final rows = await JoinRequestService.pending(widget.bookclubId);
      if (mounted) setState(() => _pending = rows.length);
    } catch (e) {
      debugPrint('PENDING COUNT ERROR: $e');
    }
  }

  /// Opens a page. Form pages close with true after saving; [always] is for
  /// pages that save as you go.
  Future<void> _open(Widget page, {bool always = false}) async {
    final saved = await Navigator.push<bool>(
      context,
      MaterialPageRoute(builder: (_) => page),
    );
    if (saved != true && !always) return;
    widget.onChanged?.call();
    if (mounted) await _load();
  }

  /// A club that was just made public without saying what it is about goes on
  /// to that page next, like in onboarding.
  Future<void> _openPrivacy(Map<String, dynamic> before) async {
    await _open(PrivacySettingsPage(clubId: widget.bookclubId, club: before));
    final now = _club;
    if (!mounted || now == null) return;
    final wentPublic =
        before['is_private'] == true && now['is_private'] == false;
    final described = now['language'] != null &&
        ((now['interests'] as List?) ?? const []).isNotEmpty;
    if (wentPublic && !described) {
      await _open(DiscoverySettingsPage(clubId: widget.bookclubId, club: now));
    }
  }

  static String _count(int n, String one, String many) =>
      n == 1 ? '1 $one' : '$n $many';

  String _rules(Map<String, dynamic> c) {
    final n = ((c['rules'] as List?) ?? const []).length;
    if (n == 0) return 'None yet';
    return c['rules_enabled'] == true ? _count(n, 'rule', 'rules') : 'Off';
  }

  String _privacy(Map<String, dynamic> c) => ClubAccess(
        isPrivate: c['is_private'] == true,
        approvalRequired: c['approval_required'] != false,
      ).label;

  String _discovery(Map<String, dynamic> c) {
    final n = ((c['interests'] as List?) ?? const []).length;
    return [
      languageLabel(c['language'] as String?) ?? 'No language yet',
      locationLabel(c['country'] as String?),
      if (n > 0) _count(n, 'interest', 'interests'),
    ].join(', ');
  }

  Widget _face(Map<String, dynamic> c) {
    final tagline = ((c['bio'] as String?) ?? '').trim();
    return Center(
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: () =>
            _open(ClubProfileSettingsPage(clubId: widget.bookclubId, club: c)),
        child: Column(
          children: [
            ClubAvatar(imageUrl: c['image_url'] as String?, size: 104),
            const SizedBox(height: 14),
            Text((c['name'] as String?) ?? '',
                textAlign: TextAlign.center,
                style: GoogleFonts.breeSerif(fontSize: 24, height: 1.15)),
            if (tagline.isNotEmpty) ...[
              const SizedBox(height: 4),
              Text(tagline,
                  textAlign: TextAlign.center,
                  style: GoogleFonts.figtree(
                      fontSize: 14.5, color: const Color(0xFF7C7C7C))),
            ],
          ],
        ),
      ),
    );
  }

  List<Widget> _content(Map<String, dynamic> c) {
    final id = widget.bookclubId;
    final n = _counts;
    return [
      _face(c),
      const SizedBox(height: 28),
      SettingsGroup(
        title: 'Your bookclub',
        children: [
          SettingsRow(
            icon: Icons.edit_outlined,
            title: 'Picture, name and tagline',
            value: c['name'] as String?,
            onTap: () => _open(ClubProfileSettingsPage(clubId: id, club: c)),
          ),
          SettingsRow(
            icon: Icons.forum_outlined,
            title: 'Social media links',
            value: n == null
                ? null
                : n.links == 0
                    ? 'None yet'
                    : _count(n.links, 'link', 'links'),
            onTap: () => _open(
                ClubLinksSettingsPage(
                    clubId: id, clubName: (c['name'] as String?) ?? ''),
                always: true),
          ),
          SettingsRow(
            icon: Icons.gavel_rounded,
            title: 'House rules',
            value: _rules(c),
            onTap: () => _open(ClubRulesSettingsPage(clubId: id, club: c)),
          ),
          SettingsRow(
            icon: Icons.auto_stories_outlined,
            title: 'Past books',
            value: n == null
                ? null
                : n.books == 0
                    ? 'None yet'
                    : _count(n.books, 'book', 'books'),
            onTap: () =>
                _open(ClubPastBooksSettingsPage(clubId: id), always: true),
          ),
        ],
      ),
      SettingsGroup(
        title: 'Doors and discovery',
        children: [
          SettingsRow(
            icon: Icons.lock_outline_rounded,
            title: 'Privacy',
            value: _privacy(c),
            onTap: () => _openPrivacy(c),
          ),
          SettingsRow(
            icon: Icons.language_rounded,
            title: 'Language, region and interests',
            value: _discovery(c),
            onTap: () => _open(DiscoverySettingsPage(clubId: id, club: c)),
          ),
        ],
      ),
      SettingsGroup(
        title: 'Members',
        children: [
          SettingsRow(
            icon: Icons.group_outlined,
            title: 'Manage members',
            value: n == null ? null : _count(n.members, 'member', 'members'),
            onTap: () =>
                _open(ManageMembersPage(bookclubId: id), always: true),
          ),
          SettingsRow(
            icon: Icons.how_to_reg_outlined,
            title: 'Join requests',
            value: _pending == 0 ? 'None waiting' : 'Waiting for your answer',
            badge: _pending,
            onTap: () =>
                _open(PendingRequestsPage(bookclubId: id), always: true),
          ),
          SettingsRow(
            icon: Icons.link_rounded,
            title: 'Share your invitation',
            onTap: () => _open(ShareLinkPage(clubId: id)),
          ),
          SettingsRow(
            icon: Icons.person_add_alt_outlined,
            title: 'Add members by username',
            onTap: () => _open(AddMembersPage(clubId: id), always: true),
          ),
        ],
      ),
      if (DateTime.now().month == DateTime.december)
        SettingsGroup(
          title: 'End of the year',
          children: [
            SettingsRow(
              icon: Icons.how_to_vote_outlined,
              title: 'Year-end voting',
              onTap: () => openYearEndSetup(context, id),
            ),
          ],
        ),
      Center(
        child: Footer(
          description:
              "Deleting the bookclub deletes everything in it: the books, the reading progress, the members and the discussions.",
          link: "Delete Bookclub",
          spacing: 14,
          onTap: () => showDeleteBookclubFlow(
            context: context,
            bookclubId: id,
            imageUrl: (c['image_url'] as String?) ?? '',
          ),
        ),
      ),
    ];
  }

  @override
  Widget build(BuildContext context) {
    final club = _club;
    return Scaffold(
      backgroundColor: Colors.white,
      body: Stack(
        children: [
          SafeArea(
            child: SingleChildScrollView(
              padding: EdgeInsets.fromLTRB(
                22,
                // clears the header, with or without a status bar
                (headerTop(context) + 85 - MediaQuery.paddingOf(context).top)
                    .clamp(0.0, 125.0),
                22,
                30,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: club != null
                    ? _content(club)
                    : [
                        _failed
                            ? ClubListStatus(
                                title: 'Couldn\'t load the settings',
                                body: 'Check your connection and try again.',
                                actionLabel: 'Try again',
                                onAction: _load,
                              )
                            : const ClubListStatus(loading: true),
                      ],
              ),
            ),
          ),
          GoBackHeaderTab(
            pageName: "Bookclub Settings",
            goBackLabel: "Go Back",
            onPressed: () => Navigator.pop(context),
          ),
        ],
      ),
    );
  }
}

class CreateBookPollPage extends StatefulWidget{
  const CreateBookPollPage({
    super.key,
  });

  @override
  State<CreateBookPollPage> createState() => _CreateBookPollState();
  
}

class _CreateBookPollState extends State<CreateBookPollPage>{
  int bookPollCount = 1;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      body: Stack(
        children: [

          SafeArea(
            child: SingleChildScrollView(
              child: Column(
                children: [
                  SizedBox(height: 40,),
                  SizedBox(
                    width: double.infinity,
                    // child: Text("Book Poll"),
                  ),

                  //books 
                  Padding(
                    padding: EdgeInsetsGeometry.only(
                      top: 20,
                      left: 30, 
                      right: 30
                    ),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        for (int i = 0; i <= bookPollCount; i++)...[
                          BookCardHorizontal(crossBtn: (){
                            setState(() {
                              bookPollCount--;
                            });
                          }),
                          SizedBox(height: 20,),
                        ],
                        
                        GestureDetector(
                          onTap: (){
                            setState(() {
                              bookPollCount++;
                            });
                          },
                          child: PlusCircle(size: 30),
                        ),
                        
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
          // HEADER
          GoBackHeaderTab(
            pageName: "Book Poll",
            goBackLabel: "Cancel",
            onPressed: () {
              Navigator.pop(context);
            },
            icon: 'assets/svgs/plus_sign.svg',
            onIconPressed: (){
              setState(() {
                bookPollCount++;
              });
            },
          ),
        ],
      ),
    );
  }
}

class ManageMembersPage extends StatefulWidget {
  final String bookclubId;

  const ManageMembersPage({
    super.key,
    required this.bookclubId,
  });

  @override
  State<ManageMembersPage> createState() => _ManageMembersState();
}

class _ManageMembersState extends State<ManageMembersPage> {
  List<Map<String, dynamic>> members = [];
  bool isLoading = true;
  String? myRole;
  String? myId;

  @override
  void initState() {
    super.initState();
    loadMembers();
  }

  Future<void> loadMembers() async {
    try {
      final memberResponse = await Supabase.instance.client
          .from('bookclub_members')
          .select('user_id, role, joined_at') // <-- joined_at, not created_at
          .eq('bookclub_id', widget.bookclubId)
          .eq('status', 'active')
          .order('joined_at', ascending: true);

      final memberRows = List<Map<String, dynamic>>.from(memberResponse);

      if (memberRows.isEmpty) {
        if (!mounted) return;
        setState(() {
          members = [];
          isLoading = false;
        });
        return;
      }

      final userIds =
          memberRows.map((member) => member['user_id'] as String).toList();

      final profileResponse = await Supabase.instance.client
          .from('profiles')
          .select('id, username, avatar_url')
          .inFilter('id', userIds);

      final profileRows = List<Map<String, dynamic>>.from(profileResponse);

      final profilesById = {
        for (final profile in profileRows) profile['id']: profile,
      };

      final combinedMembers = memberRows.map((member) {
        final profile = profilesById[member['user_id']];
        return {
          ...member,
          'username': profile?['username'],
          'avatar_url': profile?['avatar_url'],
        };
      }).toList();

      // Owner first, then admins, then members (each group by join date)
      int rank(String role) => role == 'owner' ? 0 : (role == 'admin' ? 1 : 2);
      combinedMembers.sort((a, b) {
        final r = rank(a['role']).compareTo(rank(b['role']));
        if (r != 0) return r;
        return (a['joined_at'] as String).compareTo(b['joined_at'] as String);
      });

      debugPrint('MEMBERS LOADED: $combinedMembers');

      if (!mounted) return;
      setState(() {
        members = combinedMembers;
        isLoading = false;
      });

      final uid = Supabase.instance.client.auth.currentUser?.id;
      final mine = combinedMembers.where((m) => m['user_id'] == uid).toList();

      setState(() {
        members = combinedMembers;
        myId = uid;
        myRole = mine.isEmpty ? null : mine.first['role'] as String?;
        isLoading = false;
      });
    } catch (e) {
      debugPrint('ERROR LOADING MEMBERS: $e');
      if (!mounted) return;
      setState(() => isLoading = false);
    }
  }

  void _showError(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message)),
    );
  }

  Future<void> changeRole(String userId, String newRole) async {
    try {
      await Supabase.instance.client.rpc('set_member_role', params: {
        'p_bookclub_id': widget.bookclubId,
        'p_user_id': userId,
        'p_role': newRole,
      });
      await loadMembers();
    } on PostgrestException catch (e) {
      debugPrint('ERROR CHANGING ROLE: ${e.message}');
      _showError(e.message);
    } catch (e) {
      debugPrint('ERROR CHANGING ROLE: $e');
      _showError('Could not change role.');
    }
  }

  // Future<void> changeRole(String userId, String newRole) async {
  //   try {
  //     // .select() returns the updated rows so we can detect silent RLS blocks
  //     final updated = await Supabase.instance.client
  //         .from('bookclub_members')
  //         .update({'role': newRole})
  //         .eq('bookclub_id', widget.bookclubId)
  //         .eq('user_id', userId)
  //         .eq('status', 'active')
  //         .select();

  //     if (updated.isEmpty) {
  //       _showError('Could not change role (no permission?).');
  //       return;
  //     }

  //     await loadMembers();
  //   } catch (e) {
  //     debugPrint('ERROR CHANGING MEMBER ROLE: $e');
  //     _showError('Could not change role.');
  //   }
  // }

  Future<void> removeMember(String userId) async {
    try {
      await Supabase.instance.client.rpc(
        'remove_bookclub_member',
        params: {'p_bookclub_id': widget.bookclubId, 'p_user_id': userId},
      );
      await loadMembers();
    } on PostgrestException catch (e) {
      debugPrint('ERROR REMOVING MEMBER: ${e.message} | ${e.details} | ${e.hint}');
      _showError(e.message);
    } catch (e) {
      debugPrint('ERROR REMOVING MEMBER: $e');
      _showError('Could not remove member.');
    }
  }

  Future<void> _confirmRemove(String userId, String username) async {
    final confirmed = await showModalBottomSheet<bool>(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      // tapping outside or dragging down closes it and returns null
      isDismissible: true,
      enableDrag: true,
      builder: (sheetContext) {
        return Container(
          decoration: const BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
          ),
          child: SafeArea(
            left: false,
            right: false,
            top: false,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(24, 12, 24, 20),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  // drag handle
                  Container(
                    width: 40,
                    height: 4,
                    decoration: BoxDecoration(
                      color: Colors.black.withOpacity(0.12),
                      borderRadius: BorderRadius.circular(2),
                    ),
                  ),
                  const SizedBox(height: 28),

                  Text(
                    'Remove member?',
                    style: GoogleFonts.breeSerif(fontSize: 24),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'Are you sure you want to remove $username from this bookclub?',
                    textAlign: TextAlign.center,
                    style: GoogleFonts.figtree(
                      fontSize: 16,
                      color: const Color(0xFFA2A2A2),
                    ),
                  ),
                  const SizedBox(height: 28),

                  // Remove (gradient, same look as your other buttons)
                  GestureDetector(
                    onTap: () => Navigator.pop(sheetContext, true),
                    child: Container(
                      width: double.infinity,
                      height: 54,
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(14),
                        gradient: const LinearGradient(
                          colors: [Color(0xFFE74265), Color(0xFFF7D7DE)],
                          stops: [0.45, 1.0],
                        ),
                      ),
                      child: Text(
                        'Remove member',
                        style: GoogleFonts.figtree(
                          color: Colors.white,
                          fontSize: 17,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 8),

                  // Cancel
                  TextButton(
                    onPressed: () => Navigator.pop(sheetContext, false),
                    style: TextButton.styleFrom(
                      minimumSize: const Size.fromHeight(48),
                    ),
                    child: Text(
                      'Cancel',
                      style: GoogleFonts.figtree(
                        color: Colors.black54,
                        fontSize: 16,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );

    // true only when "Remove member" was tapped; outside tap gives null
    if (confirmed == true) {
      await removeMember(userId);
    }
  }

  // Future<void> _confirmRemove(String userId, String username) async {
  //   final confirmed = await showDialog<bool>(
  //     context: context,
  //     builder: (context) => AlertDialog(
  //       backgroundColor: Colors.white,
  //       title: Text('Remove member?', style: GoogleFonts.breeSerif()),
  //       content: Text(
  //         'Are you sure you want to remove $username from this bookclub?',
  //         style: GoogleFonts.figtree(),
  //       ),
  //       actions: [
  //         TextButton(
  //           onPressed: () => Navigator.pop(context, false),
  //           child: Text('Cancel',
  //               style: GoogleFonts.figtree(color: Colors.black54)),
  //         ),
  //         TextButton(
  //           onPressed: () => Navigator.pop(context, true),
  //           child: Text('Remove',
  //               style: GoogleFonts.figtree(
  //                 color: const Color(0xFFE74265),
  //                 fontWeight: FontWeight.bold,
  //               )),
  //         ),
  //       ],
  //     ),
  //   );

  //   if (confirmed == true) {
  //     await removeMember(userId);
  //   }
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
                : SingleChildScrollView(
                    child: Column(
                      children: [
                        const SizedBox(height: 40),
                        Padding(
                          padding: const EdgeInsets.only(
                            top: 20,
                            left: 30,
                            right: 30,
                          ),
                          child: Column(
                            children: [
                              for (int i = 0; i < members.length; i++) ...[
                                MemberManageCard(
                                  username:
                                      members[i]['username'] ?? 'Unknown User',
                                  avatarImage: members[i]['avatar_url'],
                                  joinedOn: formatDate(members[i]['joined_at']),
                                  role: members[i]['role'],
                                  onMakeAdmin: () => changeRole(
                                    members[i]['user_id'],
                                    'admin',
                                  ),
                                  onDemoteAdmin: () => changeRole(
                                    members[i]['user_id'],
                                    'member',
                                  ),
                                  onRemove: () => _confirmRemove(
                                    members[i]['user_id'],
                                    members[i]['username'] ?? 'this user',
                                  ),
                                  canChangeRole: myRole == 'owner' && members[i]['role'] != 'owner',
                                  canRemove: members[i]['user_id'] != myId &&
                                      ((myRole == 'owner' && members[i]['role'] != 'owner') ||
                                      (myRole == 'admin' && members[i]['role'] == 'member')),
                                  onProfileTap: () => openProfile(context, members[i]['user_id'] as String?),
                                ),
                                if (i != members.length - 1) ...[
                                  const SizedBox(height: 10),
                                  Divider(
                                    color: Colors.black.withOpacity(0.05),
                                  ),
                                  const SizedBox(height: 10),
                                ],
                              ],
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
          ),
          GoBackHeaderTab(
            pageName: "Manage Members",
            goBackLabel: "Go Back",
            onPressed: () => Navigator.pop(context),
          ),
        ],
      ),
    );
  }
}

class MemberManageCard extends StatelessWidget {
  final String username;
  final String? avatarImage;
  final String? joinedOn;
  final String role;

  final VoidCallback onMakeAdmin;
  final VoidCallback onDemoteAdmin;
  final VoidCallback onRemove;
  final bool canChangeRole;
  final bool canRemove;
  final VoidCallback? onProfileTap;
  // constructor: required this.canChangeRole, required this.canRemove,

  const MemberManageCard({
    super.key,
    required this.username,
    required this.avatarImage,
    required this.joinedOn,
    required this.role,
    required this.onMakeAdmin,
    required this.onDemoteAdmin,
    required this.onRemove,
    required this.canChangeRole,
    required this.canRemove,
    this.onProfileTap,
  });

  @override
  Widget build(BuildContext context) {
    final bool isOwner = role == 'owner';
    final bool isAdmin = role == 'admin';
    final bool hasAvatar = avatarImage != null && avatarImage!.isNotEmpty;

    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        // Member info
        Expanded(
          child: Row(
            children: [
              GestureDetector(
                onTap: onProfileTap,
                child: 
                CircleAvatar(
                  radius: 15,
                  backgroundImage: avatarProvider(avatarImage),
                )
              ),
              const SizedBox(width: 7),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Flexible(
                          child: Text(
                            username,
                            overflow: TextOverflow.ellipsis,
                            style: GoogleFonts.breeSerif(fontSize: 12),
                          ),
                        ),
                        // Owner badge
                        if (isOwner)
                          Padding(
                            padding: const EdgeInsets.only(left: 4),
                            child: SvgPicture.asset(
                              'assets/svgs/badge.svg',
                              width: 10,
                            ),
                          ),
                      ],
                    ),
                    if (joinedOn != null)
                      Text(
                        "Joined $joinedOn",
                        style: GoogleFonts.figtree(
                          color: Colors.black.withOpacity(0.5),
                          fontSize: 12,
                        ),
                      ),
                  ],
                ),
              ),
            ],
          ),
        ),

        // Actions (hidden for the owner)
        if (canChangeRole || canRemove)
          Row(
            children: [
              if (canChangeRole)
                GestureDetector(
                  onTap: isAdmin ? onDemoteAdmin : onMakeAdmin,
                  child: Text(
                    isAdmin ? "Demote Admin" : "Make Admin",
                    style: GoogleFonts.figtree(
                      color: const Color(0xFFE74265),
                      fontWeight: FontWeight.bold,
                      fontSize: 14,
                    ),
                  ),
                ),
              if (canChangeRole && canRemove) const SizedBox(width: 12),
              if (canRemove)
                GestureDetector(
                  onTap: onRemove,
                  child: const Icon(Icons.delete_outline,
                      color: Color(0xFFE74265), size: 20),
                ),
            ],
          ),
      ],
    );
  }
}
class PendingRequestsPage extends StatefulWidget {
  final String bookclubId;

  const PendingRequestsPage({super.key, required this.bookclubId});

  @override
  State<PendingRequestsPage> createState() => _PendingRequestsState();
}

class _PendingRequestsState extends State<PendingRequestsPage> {
  final supabase = Supabase.instance.client;

  List<Map<String, dynamic>> requests = [];
  String bookclubName = 'bookclub';
  bool isLoading = true;
  String? busyRequestId;

  @override
  void initState() {
    super.initState();
    load();
  }

  Future<void> load() async {
    try {
      final club = await supabase
          .from('bookclubs')
          .select('name')
          .eq('id', widget.bookclubId)
          .maybeSingle();

      final rows = await JoinRequestService.pending(widget.bookclubId);

      if (!mounted) return;
      setState(() {
        bookclubName = (club?['name'] as String?) ?? 'bookclub';
        requests = rows;
        isLoading = false;
      });
    } catch (error) {
      debugPrint('PENDING REQUESTS ERROR: $error');
      if (!mounted) return;
      setState(() => isLoading = false);
    }
  }

  Future<void> review(Map<String, dynamic> request, bool approve) async {
    if (busyRequestId != null) return;

    final online = await NetworkGuard.ensureOnline(context);
    if (!online || !mounted) return;

    final requestId = request['request_id'] as String;
    setState(() => busyRequestId = requestId);

    try {
      await JoinRequestService.review(requestId, approve);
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

  String ago(String iso) {
    final diff = DateTime.now().difference(DateTime.parse(iso).toLocal());
    if (diff.inMinutes < 1) return 'now';
    if (diff.inMinutes < 60) return '${diff.inMinutes} min';
    if (diff.inHours < 24) return '${diff.inHours} hrs';
    return '${diff.inDays} d';
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      body: Stack(
        children: [
          SafeArea(
            child: isLoading
                ? const Center(child: CircularProgressIndicator())
                : requests.isEmpty
                    ? Center(
                        child: Padding(
                          padding: const EdgeInsets.only(
                              right: 50, left: 50, top: 250),
                          child: EmptyState(
                            message: "No pending requests",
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
                            for (final r in requests) ...[
                              JoinRequestCard(
                                username: (r['username'] as String?) ?? 'Someone',
                                avatarUrl: r['avatar_url'] as String?,
                                bookclubName: bookclubName,
                                message: r['message'] as String?,
                                time: ago(r['created_at'] as String),
                                busy: busyRequestId == r['request_id'],
                                onApprove: () => review(r, true),
                                onDeny: () => review(r, false),
                                onProfileTap: r['requester_id'] == null
                                    ? null
                                    : () => Navigator.push(
                                          context,
                                          MaterialPageRoute(
                                            builder: (_) =>
                                                PublicProfilePage(userId: r['requester_id'] as String),
                                          ),
                                        ),
                              ),
                              const Divider(color: Color(0xFFE6E6E6)),
                            ],
                          ],
                        ),
                      ),
          ),
          GoBackHeaderTab(
            pageName: "Pending Requests",
            goBackLabel: "Go Back",
            onPressed: () => Navigator.pop(context),
          ),
        ],
      ),
    );
  }
}

class PendingRequestCard extends StatelessWidget {
  final String username;
  final String? avatarUrl;
  final String bookclubName;
  final String time;
  final bool busy;
  final VoidCallback onApprove;
  final VoidCallback onDeny;

  const PendingRequestCard({
    super.key,
    required this.username,
    required this.avatarUrl,
    required this.bookclubName,
    required this.time,
    required this.busy,
    required this.onApprove,
    required this.onDeny,
  });

  @override
  Widget build(BuildContext context) {
    final pink =
        GoogleFonts.figtree(fontSize: 14, color: const Color(0xFFE74265));
    final hasAvatar = avatarUrl != null && avatarUrl!.isNotEmpty;

    return Padding(
      padding: const EdgeInsets.only(top: 5, bottom: 5, right: 30, left: 30),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          CircleAvatar(
            radius: 12,
            backgroundImage: avatarProvider(avatarUrl),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(username, style: GoogleFonts.breeSerif(fontSize: 14)),
                    Text(
                      time,
                      style: GoogleFonts.figtree(
                        fontSize: 12,
                        color: const Color(0xFFA2A2A2),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 4),
                Text(
                  'A user by the name of “$username” wants to join your “$bookclubName” group.',
                  style: GoogleFonts.figtree(
                    fontSize: 12,
                    color: const Color(0xFFA2A2A2),
                  ),
                ),
                const SizedBox(height: 12),
                Row(
                  mainAxisAlignment: MainAxisAlignment.end,
                  children: busy
                      ? [
                          const SizedBox(
                            width: 16,
                            height: 16,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          ),
                        ]
                      : [
                          GestureDetector(
                            onTap: onApprove,
                            child: Text(
                              'Approve',
                              style: pink.copyWith(fontWeight: FontWeight.bold),
                            ),
                          ),
                          const SizedBox(width: 20),
                          GestureDetector(
                            onTap: onDeny,
                            child: Text('Deny', style: pink),
                          ),
                        ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

// Create announcements
// class AnnouncementsPage extends StatefulWidget{
//   const AnnouncementsPage({
//     super.key,
//   });

//   @override
//   State<AnnouncementsPage> createState() => _AnnouncementsState();
// }

// class _AnnouncementsState extends State<AnnouncementsPage>{
//   DateTime _focusedDay = DateTime.now();
//   DateTime? _selectedDay;

//   final Map<DateTime, List<String>> _announcements = {
//     DateTime(2025, 3, 12): ['New book selection!'],
//     DateTime(2025, 3, 15): ['Location change', 'Reminder'],
//     DateTime(2025, 3, 24): ['Meeting this Friday at 7pm'],
//   };

//   List<String> _getAnnouncementsForDay(DateTime day) {
//     // Normalizes time to midnight so the map key lookup works
//     final key = DateTime(day.year, day.month, day.day);
//     return _announcements[key] ?? [];
//   }

//   @override
//   Widget build(BuildContext context) {
//     return Scaffold(
//       backgroundColor: Colors.white,
//       body: Stack(
//         children: [
//           SafeArea(
//             child: SingleChildScrollView(
//               child:  Padding(
//                 padding: EdgeInsetsGeometry.only(
//                   top: 30,
//                   right: 10,
//                   left: 10
//                   ),
//                   child: Column(
//                     crossAxisAlignment: CrossAxisAlignment.start,
//                     children: [
//                       SizedBox(height: 30),

//                       TableCalendar(
//                         firstDay: DateTime(2020),
//                         lastDay: DateTime(2030),
//                         focusedDay: _focusedDay,
//                         selectedDayPredicate: (day) => isSameDay(_selectedDay, day),
//                         onDaySelected: (selectedDay, focusedDay) {
//                           setState(() {
//                             _selectedDay = selectedDay;
//                             _focusedDay = focusedDay;
//                           });
//                         },
//                         eventLoader: _getAnnouncementsForDay,
//                         calendarStyle: CalendarStyle(
//                           todayDecoration: BoxDecoration(
//                             color: Colors.black,
//                             shape: BoxShape.circle,
//                           ),
//                           selectedDecoration: BoxDecoration(
//                             color: Color(0xFFE8364A),
//                             shape: BoxShape.circle,
//                           ),
//                           markerDecoration: BoxDecoration(
//                             color: Color(0xFFE8364A),
//                             shape: BoxShape.circle,
//                           ),
//                         ),
//                       ),

//                       Divider(),

//                       Padding(
//                         padding: EdgeInsets.symmetric(horizontal: 20, vertical: 12),
//                         child: Text(
//                           'Announcements',
//                           style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
//                         ),
//                       ),

//                       // No ListView — just map directly to Column children
//                       ..._getAnnouncementsForDay(_selectedDay ?? DateTime.now())
//                           .map((title) => ListTile(title: Text(title)))
//                           .toList(),

//                       if (_getAnnouncementsForDay(_selectedDay ?? DateTime.now()).isEmpty)
//                         Padding(
//                           padding: EdgeInsets.all(20),
//                           child: Text(
//                             'No announcements for this day.',
//                             style: TextStyle(color: Colors.grey),
//                           ),
//                         ),
//                     ],
//                 ),
//               ),
             
//             ),
//           ),

//           GoBackHeaderTab(
//             pageName: "",
//             goBackLabel: "Go Back",
//             onPressed: () => Navigator.pop(context),
//           ),
//         ],
//       ),
//     );
//   }
// }
