import 'package:deer_bookclub_app/widgets/popups/app_feedback.dart';
import 'package:deer_bookclub_app/widgets/popups/bookclub_popup.dart';
import 'package:deer_bookclub_app/widgets/popups/account_switch_sheet.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'contact_us_page.dart';
import 'report_an_issue.dart';
import 'account_settings_pages.dart';
import 'blocked_people_page.dart';
import 'appearance_page.dart';
import 'theme_color_page.dart';
import 'book_files_page.dart';
import 'share_passes_page.dart';
import 'app_stats_page.dart';
import 'package:deer_bookclub_app/screens/Auth/forget_password_page.dart';
import 'package:deer_bookclub_app/screens/Auth/privacy_policy_sheet.dart';
import 'package:deer_bookclub_app/screens/Onboarding/goodreads/goodreads_flow.dart';
import 'package:deer_bookclub_app/screens/epub/reader/copies/own_copies.dart';
import 'package:deer_bookclub_app/screens/epub/reader/saved/saved_books_page.dart';
import 'package:deer_bookclub_app/services/app_stats.dart';
import 'package:deer_bookclub_app/services/app_theme.dart';
import 'package:deer_bookclub_app/services/auth_social_service.dart';
import 'package:deer_bookclub_app/widgets/theme/theme_color.dart';
import 'package:deer_bookclub_app/services/network_guard.dart';
import 'package:deer_bookclub_app/services/profile_cache_service.dart';
import 'package:deer_bookclub_app/widgets/avatars/user_avatar.dart';
import 'package:deer_bookclub_app/widgets/buttons/plus_button.dart';
import 'package:deer_bookclub_app/widgets/cards/book_card_horizontal.dart';
import 'package:deer_bookclub_app/widgets/headers/go_back_header_tab.dart';
import 'package:deer_bookclub_app/widgets/settings/settings_group.dart';
import 'package:deer_bookclub_app/services/year_end_service.dart';
import 'year_end_anytime_page.dart';
import 'package:deer_bookclub_app/widgets/settings/settings_list_page.dart';
import 'package:deer_bookclub_app/widgets/theme/app_colors.dart';

/// Everything about your own account. Looks the same as the settings of a
/// bookclub (SettingsListPage), and everything asked during profile setup can
/// be changed here.
class AccountSettingsPage extends StatefulWidget {
  const AccountSettingsPage({super.key});

  @override
  State<AccountSettingsPage> createState() => _AccountSettingsPage();
}

class _AccountSettingsPage extends State<AccountSettingsPage> {
  Map<String, dynamic>? _profile;
  bool _failed = false;
  bool _deleting = false;
  OwnCopiesSetting? _bookFiles;
  YearEndAnytime? _yearEnd;
  bool _ownsApp = false;

  User? get _user => Supabase.instance.client.auth.currentUser;

  @override
  void initState() {
    super.initState();
    _load();
    _loadBookFiles();
    _loadYearEnd();
    AppStats.canSee().then((yes) {
      if (yes && mounted) setState(() => _ownsApp = true);
    });
  }

  Future<void> _loadBookFiles() async {
    try {
      final setting = await OwnCopiesSetting.load();
      if (mounted) setState(() => _bookFiles = setting);
    } catch (e) {
      debugPrint('BOOK FILES SETTING ERROR: $e'); // the row stays hidden
    }
  }

  Future<void> _loadYearEnd() async {
    try {
      final setting = await YearEndAnytime.load();
      if (mounted) setState(() => _yearEnd = setting);
    } catch (e) {
      debugPrint('YEAR-END SETTING ERROR: $e'); // the row stays hidden
    }
  }

  /// What is saved on the phone first, then the latest from the server.
  Future<void> _load() async {
    final user = _user;
    if (user == null) return;
    if (_failed) setState(() => _failed = false);
    try {
      final saved = await ProfileCacheService.load(user.id);
      if (mounted && saved != null) setState(() => _profile = saved);

      final fresh = await Supabase.instance.client
          .from('profiles')
          .select()
          .eq('id', user.id)
          .single();
      fresh['email'] = user.email;
      await ProfileCacheService.save(user.id, fresh);
      if (mounted) setState(() => _profile = fresh);
    } catch (e) {
      debugPrint('ACCOUNT SETTINGS LOAD ERROR: $e');
      if (mounted) setState(() => _failed = true);
    }
  }

  Future<void> _open(Widget page) async {
    final saved = await Navigator.push<bool>(
      context,
      MaterialPageRoute(builder: (_) => page),
    );
    if (saved == true && mounted) await _load();
  }

  // delete account function
  Future<void> _deleteAccount() async {
    if (_deleting) return;
    final online = await NetworkGuard.ensureOnline(context,
        message: 'You\'re not connected to the internet.');
    if (!online || !mounted) return;

    _deleting = true;
    try {
      // The Edge Function deletes the user on the server.
      final appleCode = await SocialAuthService.appleCodeForDeletion();
      await Supabase.instance.client.functions.invoke('delete-account',
          body: {if (appleCode != null) 'apple_code': appleCode});
      debugPrint('Account deleted on the server');

      if (!mounted) return;
      // Forget the deleted account on this phone, then move to another saved
      // profile (or the login page when there isn't one).
      await logOutAndContinue(context);
    } on SocialSignInCancelled {
      // they closed Apple's window: keep the account
      if (mounted) Navigator.of(context).maybePop();
    } on FunctionException catch (e) {
      debugPrint('DELETE ACCOUNT FAILED: status=${e.status} details=${e.details}');
      final d = e.details;
      _deleteFailed(d is Map ? d['error']?.toString() : e.reasonPhrase);
    } catch (e) {
      debugPrint('DELETE ACCOUNT FAILED: $e');
      _deleteFailed(null);
    } finally {
      _deleting = false;
    }
  }

  void _deleteFailed(String? detail) {
    if (!mounted) return;
    Navigator.of(context).maybePop(); // close the confirmation sheet
    ScaffoldMessenger.of(context)
      ..clearSnackBars()
      ..showSnackBar(SnackBar(
        content: Text(detail == null || detail.isEmpty
            ? 'Couldn\'t delete your account. Please try again.'
            : 'Couldn\'t delete your account: $detail'),
      ));
  }

  void _confirmDelete() {
    showModalBottomSheet(
      context: context, 
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (context) => BookclubLeavePopup(
        avatar: UserAvatar(
            avatarUrl: _profile?['avatar_url'] as String?, size: 65),
        question: "Delete your account forever? Any bookclubs you own will be deleted for all members, with their books and comments",
        firstButtonText: "Yes, Delete",
        firstButtonOnPressed: () async {
          await _deleteAccount();
        },
        secondButtonText: "No, Don't Delete",
        secondButtonOnPressed: () {
          Navigator.pop(context);
        },
      )
    );
  }

  List<Widget> _content(Map<String, dynamic> p) {
    final email = _user?.email ?? '';
    // an account from before Google and Apple sign-in may not list its methods
    final methods = SocialAuthService.signInMethods;
    final hasPassword = methods.isEmpty || methods.contains('email');
    final interests = ((p['interests'] as List?) ?? const []).length;
    final linked = ((p['goodreads_url'] as String?) ?? '').trim().isNotEmpty;
    return [
      SettingsFace(
        avatar: UserAvatar(avatarUrl: p['avatar_url'] as String?, size: 104),
        name: (p['username'] as String?) ?? '',
        line: ((p['bio'] as String?) ?? '').trim(),
        onTap: () => _open(ProfileSettingsPage(profile: p)),
      ),
      if (_ownsApp)
        SettingsGroup(
          title: 'Deer Bookclub team',
          children: [
            SettingsRow(
              icon: Icons.insights_rounded,
              title: 'App stats',
              description: 'Who keeps using the app, and what goes wrong in it',
              onTap: () => _open(const AppStatsPage()),
            ),
            if (_bookFiles case final files? when files.canChange)
              SettingsRow(
                icon: Icons.file_copy_outlined,
                title: 'Book files',
                description:
                    'Whether members add their own EPUB. For the whole app, only you see this',
                value: files.on ? 'Own copies' : 'Shared',
                onTap: () async {
                  await _open(BookFilesPage(ownCopies: files.on));
                  _loadBookFiles();
                },
              ),
            if (_yearEnd case final yearEnd? when yearEnd.canChange)
              SettingsRow(
                icon: Icons.how_to_vote_outlined,
                title: 'Year-end voting and recap',
                description:
                    'Whether clubs can open them in any month. Turn this off before launch',
                value: yearEnd.on ? 'Any time' : 'December',
                onTap: () async {
                  await _open(YearEndAnytimePage(on: yearEnd.on));
                  _loadYearEnd();
                },
              ),
            if (_bookFiles?.canChange == true)
              SettingsRow(
                icon: Icons.verified_outlined,
                title: 'Share any document',
                description:
                    'Pick who can share any document with their bookclubs',
                onTap: () => _open(const SharePassesPage()),
              ),
          ],
        ),
      SettingsGroup(
        title: 'Your profile',
        children: [
          SettingsRow(
            icon: Icons.edit_outlined,
            title: 'Profile details',
            description: 'Your picture, username, bio and gender',
            onTap: () => _open(ProfileSettingsPage(profile: p)),
          ),
          SettingsRow(
            icon: Icons.favorite_border_rounded,
            title: 'Reading interests',
            description: 'What you love to read, so we can suggest clubs and people',
            value: interests == 0 ? 'None yet' : '$interests picked',
            onTap: () => _open(InterestsSettingsPage(profile: p)),
          ),
          SettingsRow(
            icon: Icons.link_rounded,
            title: 'Goodreads profile',
            description: 'Link it so other readers can find you there',
            value: linked ? 'Linked' : 'Not linked',
            onTap: () => _open(GoodreadsLinkSettingsPage(profile: p)),
          ),
        ],
      ),
      SettingsGroup(
        title: 'Your books',
        children: [
          SettingsRow(
            icon: Icons.file_download_outlined,
            title: 'Import Goodreads library',
            description: 'Bring in your books from a Goodreads file',
            onTap: () => openGoodreadsImport(context),
          ),
          SettingsRow(
            icon: Icons.bookmark_border_rounded,
            title: 'Saved books',
            description: 'Finished club books you kept a copy of on this phone',
            onTap: () => _open(const SavedBooksPage()),
          ),
        ],
      ),
      SettingsGroup(
        title: 'The app',
        children: [
          ValueListenableBuilder<ThemeMode>(
            valueListenable: AppTheme.mode,
            builder: (context, mode, _) => SettingsRow(
              icon: Icons.dark_mode_outlined,
              title: 'Light and dark mode',
              description: 'White or dark pages',
              value: AppTheme.label(mode),
              onTap: () => _open(const AppearancePage()),
            ),
          ),
          ValueListenableBuilder<ThemeColor>(
            valueListenable: AppTheme.color,
            builder: (context, color, _) => SettingsRow(
              icon: Icons.palette_outlined,
              title: 'App color',
              description: 'The color of buttons, icons and links',
              value: color.label,
              onTap: () => _open(const ThemeColorPage()),
            ),
          ),
        ],
      ),
      SettingsGroup(
        title: 'Your account',
        children: [
          if (email.isNotEmpty)
            SettingsRow(
              icon: Icons.lock_outline_rounded,
              title: hasPassword ? 'Change password' : 'Set a password',
              description: hasPassword
                  ? 'We email you a code first, to make sure it\'s you'
                  : 'So you can also log in with your email',
              onTap: () => _open(ForgetPassword(email: email)),
            ),
          SettingsRow(
            icon: Icons.switch_account_outlined,
            title: 'Switch profile',
            description: 'Move to another account, or add one',
            onTap: () => showAccountSwitcher(context),
          ),
          SettingsRow(
            icon: Icons.logout_rounded,
            title: 'Log out',
            description: email.isEmpty
                ? 'Leave this account on this phone'
                : 'Signed in as $email',
            onTap: () => logOutAndContinue(context),
          ),
        ],
      ),
      SettingsGroup(
        title: 'Safety and privacy',
        children: [
          SettingsRow(
            icon: Icons.block_rounded,
            title: 'Blocked people',
            description: 'See who you blocked, and unblock them',
            onTap: () => _open(const BlockedPeoplePage()),
          ),
          SettingsRow(
            icon: Icons.shield_outlined,
            title: 'Community rules and privacy policy',
            description: 'What is allowed here, and what we do with your data',
            onTap: () => showPrivacyPolicySheet(context, readOnly: true),
          ),
        ],
      ),
      SettingsGroup(
        title: 'Help',
        children: [
          SettingsRow(
            icon: Icons.star_border_rounded,
            title: 'Rate the app',
            description: 'Tell us what you like, and what could be better',
            onTap: () => showAppFeedback(context),
          ),
          SettingsRow(
            icon: Icons.flag_outlined,
            title: 'Report an issue',
            description: 'Tell us when something is broken',
            onTap: () => _open(ReportAnIssuePage()),
          ),
          SettingsRow(
            icon: Icons.mail_outline_rounded,
            title: 'Contact us',
            description: 'Questions, ideas or just a hello',
            onTap: () => _open(ContactUsPage()),
          ),
        ],
      ),
      SettingsDelete(
        description:
            'Deleting your account removes your profile, and every bookclub you own with its books and comments.',
        link: 'Delete Account',
        onTap: _confirmDelete,
      ),
    ];
  }

  @override
  Widget build(BuildContext context) {
    final profile = _profile;
    return SettingsListPage(
      pageName: 'Account Settings',
      children: profile == null ? null : _content(profile),
      failed: _failed,
      onRetry: _load,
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
      backgroundColor: context.colors.page,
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

class ManageMembersPage extends StatefulWidget{
  const ManageMembersPage({
    super.key,
  });

  @override
  State<ManageMembersPage> createState() => _ManageMembersState();
}

class _ManageMembersState extends State<ManageMembersPage>{
  int members = 20;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: context.colors.page,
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
                        MemberManageCard(
                          username: "Mehad", 
                          avatarImage: "assets/pfp.png", 
                          actions: true, 
                          joinedOn: "1 Oct",
                          badge: true,
                        ),
                        const SizedBox(height: 10),
                        Divider(
                            color: context.colors.text.withOpacity(0.05),
                        ),

                        // members card
                        for (int i = 0; i <= members; i++)...[
                          const SizedBox(height: 10),
                          MemberManageCard(
                            username: "Mehad", 
                            avatarImage: "assets/pfp.png", 
                            actions: false, 
                            joinedOn: "1 Oct",
                            badge: false,
                          ),
                          const SizedBox(height: 10),
                          Divider(
                            color: context.colors.text.withOpacity(0.05),
                          ),
                        ],
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
          // HEADER
          GoBackHeaderTab(
            pageName: "Manage Members",
            goBackLabel: "Go Back",
            onPressed: () {
              Navigator.pop(context);
            },
            // icon: 'assets/svgs/plus_sign.svg',
            // onIconPressed: (){
            //   setState(() {
            //     bookPollCount++;
            //   });
            // },
          ),
        ],
      ),
    );
  }
}

class MemberManageCard extends StatelessWidget{
  final String username;
  final String avatarImage;
  final String? joinedOn;
  final bool actions;
  final bool? badge;

  const MemberManageCard({
    super.key,
    required this.username,
    required this.avatarImage,
    required this.actions,
    this.joinedOn,
    this.badge,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        // Member info
        // Padding(padding: EdgeInsetsGeometry.only(
        //   right: 10,
        //   left: 10,
        //   ),
        //   child: 
          Row(
            children: [
              CircleAvatar(
                radius: 15,
                backgroundImage: AssetImage(avatarImage),
              ),

              const SizedBox(width: 7),

              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Text(
                        username,
                        style: GoogleFonts.breeSerif(
                          fontSize: 12,
                        ),
                      ),

                      if (badge == true)
                        Padding(
                          padding: const EdgeInsets.only(left: 4),
                          child: SvgPicture.asset(
                            'assets/svgs/badge.svg',
                            width: 10,
                          ),
                        ),
                    ],
                  ),
                  SizedBox(height: 0,),
                  joinedOn != null
                  ? Text("Joined $joinedOn",
                    style: GoogleFonts.figtree(
                      color: context.colors.text.withOpacity(0.5),
                      fontSize: 12,
                    )
                  )
                  : SizedBox()
                  ,
                ],
              ),
            ],
          ),
        // ),

        // Members Actions
        actions
        ? Row(
            children: [
              GestureDetector(
                onTap: (){},
                child: Text("Make Admin",
                style: GoogleFonts.figtree(
                  color: context.colors.accent,
                  fontWeight: FontWeight.bold,
                  fontSize: 14,
                ),
                ),
              ),
              SizedBox(width: 10,),
              GestureDetector(
                onTap: (){},
                child: Text("Remove",
                style: GoogleFonts.figtree(
                  color: context.colors.accent,
                  fontWeight: FontWeight.normal,
                  fontSize: 14,
                ),
                ),
              )
            ]
          )
          : SizedBox()
          ,
      ],
    );
  }
}

class PendingRequestsPage extends StatefulWidget{

  const PendingRequestsPage({
    super.key,
  });

  @override
  State<PendingRequestsPage> createState() => _PendingRequestsState();
}

class _PendingRequestsState extends State<PendingRequestsPage>{
  int requests = 1;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: context.colors.page,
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
                      // left: 30, 
                      // right: 30
                    ),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        // members card
                        for (int i = 0; i <= requests; i++)...[
                          PendingRequestCard(),
                          Divider(
                            color: context.colors.divider,
                          ),
                        ],
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
          // HEADER
          GoBackHeaderTab(
            pageName: "Pending Requests",
            goBackLabel: "Go Back",
            onPressed: () {
              Navigator.pop(context);
            },
          ),
        ],
      ),
    );
  }
}

class PendingRequestCard extends StatefulWidget{
  const PendingRequestCard({
    super.key,
  });

  @override
  State<PendingRequestCard> createState() => _PendingRequestCardState();
}

class _PendingRequestCardState extends State<PendingRequestCard>{
  @override
  Widget build(BuildContext context) {
    return 
    Padding(padding: EdgeInsetsGeometry.only(top: 5, bottom: 5, right:30, left: 30),
      child: Column(
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [

              CircleAvatar(
                radius: 12,
                backgroundImage: AssetImage('assets/pfp.png'),
              ),

              const SizedBox(width: 12),

              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [

                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [

                        Text(
                          "Samara3838",
                          style: GoogleFonts.breeSerif(
                            fontSize: 14,
                          ),
                        ),

                        Text(
                          "23 hrs",
                          style: GoogleFonts.figtree(
                            fontSize: 12,
                            color: context.colors.textFaint,
                          ),
                        ),
                      ],
                    ),

                    const SizedBox(height: 4),

                    Text(
                      'A user by the name of "Samara3838" wants\n to join your "Deer Bookclub" group.',
                      style: GoogleFonts.figtree(
                        fontSize: 12,
                        color: context.colors.textFaint,
                      ),
                    ),

                    const SizedBox(height: 12),

                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [

                        Text("View Profile",
                        style: GoogleFonts.figtree(
                          fontSize: 14,
                          color: context.colors.accent,
                        ),
                        ),

                        Row(
                          children: [
                            Text("Approve",
                            style: GoogleFonts.figtree(
                              fontSize: 14,
                              color: context.colors.accent,
                              fontWeight: FontWeight.bold,
                            ),
                            ),
                            SizedBox(width: 20),
                            Text("Deny",
                            style: GoogleFonts.figtree(
                              fontSize: 14,
                              color: context.colors.accent,
                            ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
          // const SizedBox(height: 10),
          // Divider(
          //   color: Colors.black.withOpacity(0.05),
          // ),
        ],
      ),
    );
  }
}