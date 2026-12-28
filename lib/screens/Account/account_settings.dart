import 'package:deer_bookclub_app/screens/Auth/login_page.dart';
import 'package:deer_bookclub_app/screens/Auth/auth_page.dart';
import 'package:deer_bookclub_app/widgets/popups/bookclub_popup.dart';
import 'package:deer_bookclub_app/widgets/popups/account_switch_sheet.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'contact_us_page.dart';
import 'report_an_issue.dart';
import 'blocked_people_page.dart';
import 'package:deer_bookclub_app/screens/Auth/privacy_policy_sheet.dart';
import 'package:deer_bookclub_app/services/safety_service.dart';
// import 'package:table_calendar/table_calendar.dart';
import 'package:deer_bookclub_app/widgets/headers/go_back_header_tab.dart';
import 'package:deer_bookclub_app/widgets/Fields/custom_input_field.dart';
import 'package:deer_bookclub_app/widgets/buttons/plus_button.dart';
// import 'package:deer_bookclub_app/widgets/Fields/checkbox.dart';
import 'package:deer_bookclub_app/widgets/tiles/settings_list_item.dart';
import 'package:deer_bookclub_app/widgets/buttons/collapsible.dart';
import 'package:deer_bookclub_app/widgets/headers/footer.dart';
import 'package:deer_bookclub_app/widgets/cards/book_card_horizontal.dart';
import 'package:deer_bookclub_app/services/network_guard.dart';
import 'package:deer_bookclub_app/services/profile_cache_service.dart';
import 'connect_goodreads.dart';
import 'package:deer_bookclub_app/screens/epub/reader/saved/saved_books_page.dart';
import 'package:deer_bookclub_app/screens/Onboarding/goodreads/goodreads_flow.dart';
import 'package:deer_bookclub_app/widgets/cards/streak_card.dart';
import 'package:flutter/services.dart';
// shared profile components (same ones onboarding uses)
import 'package:deer_bookclub_app/services/profile_service.dart';
import 'package:deer_bookclub_app/widgets/avatars/profile_avatar_editor.dart';
import 'package:deer_bookclub_app/widgets/avatars/user_avatar.dart';
import 'package:deer_bookclub_app/widgets/buttons/gender_selector.dart';
import 'package:deer_bookclub_app/widgets/Fields/animated_text_area.dart';
import 'package:deer_bookclub_app/widgets/Fields/field_label.dart';
import 'package:deer_bookclub_app/models/interest_catalog.dart';
import 'package:deer_bookclub_app/widgets/interests/interest_chips.dart';

class AccountSettingsPage extends StatefulWidget{
  const AccountSettingsPage({
    super.key,
  });

  @override
  State<AccountSettingsPage> createState() => _AccountSettingsPage();
}

class _AccountSettingsPage extends State<AccountSettingsPage>{
  int ruleCount = 1;
  var changesDetected = false;
  bool isSaving = false;
  bool isLoadingProfile = true;
  final bioController = TextEditingController();
  final bioFocus = FocusNode();
  final usernameController = TextEditingController();

  // 'female' | 'male' | 'prefer_not_to_say' | null
  String? selectedGender;

  // Current avatar choice (default id, new cropped file, or existing URL)
  AvatarSelection _avatar = const AvatarSelection();

  // Reading interests (same picker + rules as onboarding step 2)
  final InterestSelection interests = InterestSelection();
  Set<String> originalInterests = {};

  String? originalBio;
  String? originalUsername;
  String? originalGender;
  String? originalAvatarUrl; // existing uploaded picture (https URL)
  String? originalDefaultId; // existing bundled default ('pfp1'..)

  String? usernameError;

  String? _validateUsername(String value) {
    final t = value.trim();
    if (t.length < 3) return 'Username must be at least 3 characters';
    if (t.length > 20) return 'Username must be 20 characters or less';
    return null;
  }

  // Did the user pick a different picture than the one saved?
  bool get _avatarChanged =>
      _avatar.file != null ||
      (_avatar.defaultId != null && _avatar.defaultId != originalDefaultId);

  bool get _interestsChanged => !interests.sameAs(originalInterests);

  // how to get session
  // final currentSession = Supabase.instance.client.auth.currentSession;

  @override
  void initState(){
    super.initState();
    bioController.addListener(_checkForChanges);
    usernameController.addListener(_checkForChanges);
    interests.addListener(_checkForChanges);

    loadProfile();
  }

  void _checkForChanges(){
    final currentBio = bioController.text;
    final currentUsername = usernameController.text;
    final error = _validateUsername(currentUsername);

    if (isLoadingProfile) {
      return;
    }

    setState(() {
      usernameError = error;
      changesDetected = error == null &&
          interests.isValidForSettings && // none, or at least 3
          (currentBio != originalBio ||
              currentUsername != originalUsername ||
              selectedGender != originalGender ||
              _avatarChanged ||
              _interestsChanged);
    });

    print('PROFILE CHANGES: username=${currentUsername != originalUsername}, '
        'bio=${currentBio != originalBio}, '
        'gender=${selectedGender != originalGender}, '
        'avatar=$_avatarChanged');
  }

    // prev bio from profiles
  Future<void> loadProfile() async{
    final user = Supabase.instance.client.auth.currentUser;

    if (user == null){
      return;
      // throw Exception('User not logged in');
    }

    try {
      var profile = await ProfileCacheService.load(user.id);
      if (profile != null) {
        print('SETTINGS PROFILE: loaded from local cache');
      } else {
        profile = await Supabase.instance.client
            .from('profiles')
            .select()
            .eq('id', user.id)
            .single();
        profile['email'] = user.email;
        await ProfileCacheService.save(user.id, profile);
        print('SETTINGS PROFILE: loaded from Supabase and cached');
      }

      final loadedUsername = profile['username'] as String? ?? '';
      final loadedBio = profile['bio'] as String? ?? '';
      final loadedGender = profile['gender'] as String?;
      final loadedAvatar = profile['avatar_url'] as String?;

      print('PROFILE LOADED: $profile');
      print('PROFILE ORIGINALS: username="$loadedUsername", '
          'bio="$loadedBio", gender="$loadedGender", '
          'avatar="$loadedAvatar"');

      originalUsername = loadedUsername;
      originalBio = loadedBio;
      originalGender = loadedGender;

      // avatar_url is either a bundled default id ('pfp3') or an https URL
      originalDefaultId = AvatarRef.isDefault(loadedAvatar) ? loadedAvatar : null;
      originalAvatarUrl =
          AvatarRef.isCustom(loadedAvatar) ? _cacheBust(loadedAvatar) : null;
      _avatar = AvatarSelection(
        defaultId: originalDefaultId,
        remoteUrl: originalAvatarUrl,
      );

      selectedGender = loadedGender;

      isLoadingProfile = true;

      final loadedInterests = ((profile['interests'] as List?) ?? const [])
          .map((e) => e.toString())
          .toSet();
      originalInterests = loadedInterests;
      interests.setAll(loadedInterests);

      usernameController.text = loadedUsername;
      bioController.text = loadedBio;

      if (mounted) {
        setState(() {
          changesDetected = false;
          isLoadingProfile = false;
        });
      }
    } catch (error, stackTrace) {
      print('PROFILE LOAD ERROR: $error');
      print(stackTrace);
      if (mounted) {
        setState(() {
          isLoadingProfile = false;
        });
      }
    }
  }

  Future<void> _saveChanges() async {
    if (isSaving) return;
    setState(() => isSaving = true);

    try {
      final user = Supabase.instance.client.auth.currentUser;
      if (user == null) return;

      final online = await NetworkGuard.ensureOnline(
        context,
        message: 'You\'re not connected to the internet.',
      );
      if (!online) return;
      if (_validateUsername(usernameController.text) != null) return;
      if (usernameController.text.trim().isEmpty) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Username can\'t be empty.')),
        );
        return;
      }

      // 1. Avatar: upload ONLY a newly cropped picture; a bundled default
      //    is saved as its id (e.g. 'pfp3') and never touches Storage.
      String? avatarValue;
      final newFile = _avatar.file;
      if (newFile != null) {
        avatarValue = await ProfileService.uploadAvatar(newFile);
      } else if (_avatar.defaultId != null &&
          _avatar.defaultId != originalDefaultId) {
        avatarValue = _avatar.defaultId;
      }

      // 2. Update the profile (null clears bio / gender, like before)
      final newUsername = usernameController.text.trim();
      final newBio = ProfileService.cleanBio(bioController.text);

      final updates = <String, dynamic>{
        'username': newUsername,
        'bio': newBio,
        'gender': selectedGender,
      };
      if (avatarValue != null) {
        updates['avatar_url'] = avatarValue;
      }
      if (_interestsChanged) {
        updates['interests'] = interests.value.toList();
      }

      print("SAVING PROFILE: $updates");

      await ProfileService.applyUpdates(updates, avatarFile: newFile);

      print("PROFILE SAVED");

      if (!mounted) return;

      setState(() {
        originalUsername = newUsername;
        originalBio = newBio ?? '';
        originalGender = selectedGender;
        originalInterests = Set.of(interests.value);
        changesDetected = false;
      });

      // Reload the saved profile so everything uses the persisted values.
      await loadProfile();
    } on PostgrestException catch (error) {
      print("ERROR SAVING PROFILE: $error");
      // 23505 = unique violation (username is unique, case-insensitive)
      if (error.code == '23505' && mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('That username is already taken.')),
        );
      } else if (SafetyService.isBlockedWords(error) && mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text(SafetyService.blockedWordsMessage)),
        );
      }
    } catch (error) {
      print("ERROR SAVING PROFILE: $error");
    } finally {
      if (mounted) setState(() => isSaving = false);
    }
  }

  bool _deleting = false;

  // delete account function
  Future<void> deleteAccount() async {
    if (_deleting) return;
    final online = await NetworkGuard.ensureOnline(context,
        message: 'You\'re not connected to the internet.');
    if (!online || !mounted) return;

    _deleting = true;
    try {
      // The Edge Function deletes the user on the server.
      await Supabase.instance.client.functions.invoke('delete-account');
      debugPrint('Account deleted on the server');

      if (!mounted) return;
      // Forget the deleted account on this phone, then move to another saved
      // profile (or the login page when there isn't one).
      await logOutAndContinue(context);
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

  void confirmationDeleteBottomSheet(){
    showModalBottomSheet(
      context: context, 
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (context) => BookclubLeavePopup(
        question: "Delete your account forever? Any bookclubs you own will be deleted for all members, with their books and comments",
        firstButtonText: "Yes, Delete",
        firstButtonOnPressed: () async {
          await deleteAccount();
        },
        secondButtonText: "No, Don't Delete",
        secondButtonOnPressed: () {
          Navigator.pop(context);
        },
      )
    );
  }

  Future<void> shareAccountLink() async {
    final user = Supabase.instance.client.auth.currentUser;

    if (user == null) return;

    final link = 'deerbookclub://user/${user.id}';

    await Clipboard.setData(
      ClipboardData(text: link),
    );

    if (!mounted) return;

    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Profile link copied!'),
      ),
    );
  }

  @override
  void dispose(){
    bioController.removeListener(_checkForChanges);
    bioController.dispose();
    bioFocus.dispose();
    interests.removeListener(_checkForChanges);
    interests.dispose();
    usernameController.removeListener(_checkForChanges);
    usernameController.dispose();
    super.dispose();
  }

  String _cacheBust(String? url) {
    if (url == null || url.isEmpty) return url ?? '';
    if (url.contains('v=')) return url;
    final separator = url.contains('?') ? '&' : '?';
    return '$url${separator}v=${DateTime.now().millisecondsSinceEpoch}';
  }

  // Log out of this profile and fall back to another saved one if there is one
  Future<void> SignOut() => logOutAndContinue(context);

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
                  const SizedBox(height: 53),

                  // Same avatar editor as onboarding (design + behaviour)
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 22),
                    child: ProfileAvatarEditor(
                      selection: _avatar,
                      avatarSize: 130,
                      gap: 18,
                      availableWidth: MediaQuery.sizeOf(context).width - 44,
                      onChanged: (v) {
                        setState(() => _avatar = v);
                        _checkForChanges();
                      },
                    ),
                  ),
                  const SizedBox(height: 30),

                  CollapsibleField(
                    title: "Account Info",
                    type: "Arrow",
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        CustomInputField(
                          label: "Account Name",
                          textController: usernameController,
                          enableError: usernameError != null,
                          errorMessage: usernameError,
                        ),
                        const SizedBox(height: 20),

                        // Same bio box + gender buttons as onboarding
                        const FieldLabel('Bio (optional)'),
                        const SizedBox(height: 8),
                        AnimatedTextArea(
                          controller: bioController,
                          focusNode: bioFocus,
                          hint: 'Tell the club a little about your reading life',
                          maxLength: ProfileService.bioMaxLength,
                          height: 100,
                        ),
                        const SizedBox(height: 20),

                        const FieldLabel('Gender (optional)'),
                        const SizedBox(height: 8),
                        GenderSelector(
                          value: selectedGender,
                          onChanged: (g) {
                            setState(() => selectedGender = g);
                            _checkForChanges();
                          },
                        ),
                        const SizedBox(height: 10),
                      ],
                    ),
                  ),
                  CollapsibleField(
                    title: "Reading Interests",
                    type: "Arrow",
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'We use these to suggest bookclubs and people to follow.',
                          style: GoogleFonts.figtree(
                            fontSize: 13,
                            color: const Color(0xFF7C7C7C),
                          ),
                        ),
                        const SizedBox(height: 14),
                        InterestChips(selection: interests, chipHeight: 38),
                        const SizedBox(height: 16),
                        Center(
                          child: InterestCounter(
                            selection: interests,
                            emptyText: 'None picked',
                          ),
                        ),
                        const SizedBox(height: 10),
                      ],
                    ),
                  ),
                  SettingsListItem(
                    title: "Connect to Goodreads",
                    onPressed: (){
                      Navigator.push(context, 
                        MaterialPageRoute(builder: 
                          (context) => ConnectGoodreads()));
                    },
                  ),
                  SettingsListItem(
                    title: "Import Goodreads Library",
                    onPressed: () => openGoodreadsImport(context),
                  ),
                  SettingsListItem(
                    title: "Saved Books",
                    onPressed: () => Navigator.push(
                      context,
                      MaterialPageRoute(
                          builder: (_) => const SavedBooksPage()),
                    ),
                  ),
                  SettingsListItem(
                    title: "Report an Issue",
                    onPressed: (){
                      Navigator.push(context, 
                        MaterialPageRoute(builder: 
                          (context) => ReportAnIssuePage()));
                    },
                  ),
                  SettingsListItem(
                    title: "Contact us",
                    onPressed: (){
                      Navigator.push(context, 
                        MaterialPageRoute(builder: 
                          (context) => ContactUsPage()));
                    },
                  ),
                  SettingsListItem(
                    title: "Blocked People",
                    onPressed: () => Navigator.push(
                      context,
                      MaterialPageRoute(
                          builder: (_) => const BlockedPeoplePage()),
                    ),
                  ),
                  SettingsListItem(
                    title: "Community Rules & Privacy Policy",
                    onPressed: () =>
                        showPrivacyPolicySheet(context, readOnly: true),
                  ),
                  SettingsListItem(
                    title: "Log Out",
                    onPressed: (){
                      SignOut();
                    },
                  ),

                  Padding(padding: EdgeInsetsGeometry.only(right: 30, left: 30),
                  child: Footer(
                      description: "If you choose to delete this account, you will lose access to your bookclubs, friends etc.",
                      link: "Delete Account Permenantly",
                      spacing: 22,
                      onTap: () {
                        confirmationDeleteBottomSheet();
                      },
                    ),
                  )
                  
                ],
              ),
            ),
          ),

          // HEADER
          GoBackHeaderTab(
            pageName: "Account Settings",
            goBackLabel: "Go Back",
            onPressed: () async {
              Navigator.pop(context);
            },
            icon: 'assets/svgs/check.svg',
            onIconPressed: (changesDetected && !isSaving) ? _saveChanges : null,
            iconOpacity: (changesDetected && !isSaving) ? 1.0 : 0.0,
            isLoading: isSaving,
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
                        MemberManageCard(
                          username: "Mehad", 
                          avatarImage: "assets/pfp.png", 
                          actions: true, 
                          joinedOn: "1 Oct",
                          badge: true,
                        ),
                        const SizedBox(height: 10),
                        Divider(
                            color: Colors.black.withOpacity(0.05),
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
                            color: Colors.black.withOpacity(0.05),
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
                      color: Colors.black.withOpacity(0.5),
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
                  color: Color(0xFFE74265),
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
                  color: Color(0xFFE74265),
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
                            color: Color(0xFFE6E6E6),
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
                            color: Color(0xFFA2A2A2),
                          ),
                        ),
                      ],
                    ),

                    const SizedBox(height: 4),

                    Text(
                      'A user by the name of "Samara3838" wants\n to join your "Deer Bookclub" group.',
                      style: GoogleFonts.figtree(
                        fontSize: 12,
                        color: Color(0xFFA2A2A2),
                      ),
                    ),

                    const SizedBox(height: 12),

                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [

                        Text("View Profile",
                        style: GoogleFonts.figtree(
                          fontSize: 14,
                          color: Color(0xFFE74265),
                        ),
                        ),

                        Row(
                          children: [
                            Text("Approve",
                            style: GoogleFonts.figtree(
                              fontSize: 14,
                              color: Color(0xFFE74265),
                              fontWeight: FontWeight.bold,
                            ),
                            ),
                            SizedBox(width: 20),
                            Text("Deny",
                            style: GoogleFonts.figtree(
                              fontSize: 14,
                              color: Color(0xFFE74265),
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