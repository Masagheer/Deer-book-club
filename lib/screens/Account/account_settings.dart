import 'package:deer_bookclub_app/screens/Auth/login_page.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'contact_us_page.dart';
import 'report_an_issue.dart';
import 'account.dart';
// import 'package:table_calendar/table_calendar.dart';
import 'package:deer_bookclub_app/widgets/Fields/image_picker.dart';
import 'package:deer_bookclub_app/widgets/Fields/textarea_field.dart';
import 'package:deer_bookclub_app/widgets/headers/go_back_header_tab.dart';
import 'package:deer_bookclub_app/widgets/Fields/custom_input_field.dart';
import 'package:deer_bookclub_app/widgets/buttons/plus_button.dart';
import 'package:deer_bookclub_app/widgets/buttons/custom_radio.dart';
// import 'package:deer_bookclub_app/widgets/Fields/checkbox.dart';
import 'package:deer_bookclub_app/widgets/tiles/settings_list_item.dart';
import 'package:deer_bookclub_app/widgets/buttons/collapsible.dart';
import 'package:deer_bookclub_app/widgets/headers/footer.dart';
import 'package:deer_bookclub_app/widgets/cards/book_card_horizontal.dart';

class AccountSettingsPage extends StatefulWidget{
  const AccountSettingsPage({
    super.key,
  });

  @override
  State<AccountSettingsPage> createState() => _AccountSettingsPage();
}

  enum Gender{
    male,
    female,
  }
class _AccountSettingsPage extends State<AccountSettingsPage>{
  int ruleCount = 1;
  var changesDetected = false;
  final bioController = TextEditingController();
  final usernameController = TextEditingController();
  Gender? selectedGender;

  String? originalBio;
  String? originalUsername;
  String? originalGender;
  // how to get session
  // final currentSession = Supabase.instance.client.auth.currentSession;

  void initState(){
    super.initState();
    bioController.addListener(_checkForChanges);
    usernameController.addListener(_checkForChanges);

    loadProfile();
  }

  void _checkForChanges(){
    final currentBio = bioController.text;
    final currentUsername = usernameController.text;

    setState(() {
      changesDetected = currentBio != originalBio || currentUsername != originalUsername || selectedGender?.name != originalGender;
    });
  }

    // prev bio from profiles
  Future<void> loadProfile() async{
    final user = Supabase.instance.client.auth.currentUser;

    if (user == null){
      return;
      // throw Exception('User not logged in');
    }

    final profile = await Supabase.instance.client.from('profiles').select().eq('id', user.id).single();
    
    // grab the original Username from profiles database
    final username = profile['username'] ?? '';
    originalUsername = username;
    // when the user starts editing the username field, it should contain the older/org bio
    usernameController.text = username;

    // grab the original bio from profiles database
    final bio = profile['bio'] ?? '';
    originalBio = bio;
    // when the user starts editing the bio field, it should contain the older/org bio
    bioController.text = bio;

    // grab the original gender from profiles database
    final gender = profile['gender'] ?? '';
    originalGender = gender;
    
    if (gender != null){
      selectedGender = Gender.values.firstWhere(
        (value) => value.name == gender,
      );
    }
  }

  Future<void> _saveChanges() async {
    final user = Supabase.instance.client.auth.currentUser;

    if (user == null) return;

    try {
      print("AUTH USER ID: ${user.id}");

      final profile = await Supabase.instance.client
          .from('profiles')
          .select('id, username, bio')
          .eq('id', user.id);

      print("PROFILE MATCHING AUTH ID: $profile");

      final response = await Supabase.instance.client
          .from('profiles')
          .update({
            'bio': bioController.text.trim(),
            'username': usernameController.text.trim(),
            'gender': selectedGender?.name,
          })
          .eq('id', user.id)
          .select();

      print("UPDATED PROFILE: $response");

      setState(() {
        // original is the updated text.
        originalUsername = usernameController.text.trim();
        originalBio = bioController.text.trim();
        changesDetected = false;
      });

      print("Bio saved successfully");

    } catch (error) {
      print("ERROR SAVING BIO: $error");
    }
  }

  void dispose(){
    bioController.removeListener(_checkForChanges);
    bioController.dispose();
    usernameController.removeListener(_checkForChanges);
    usernameController.dispose();
    super.dispose();
  }

  // use supabase signout function
  Future<void> SignOut() async{
    await Supabase.instance.client.auth.signOut();

    if (mounted){
      Navigator.pushAndRemoveUntil(
        context, 
        MaterialPageRoute(builder: (context) => LoginPage()), 
        (route) => false,
      );
    }
  }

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
                  SizedBox(height: 53,),
                  CustomImagePicker(imageWidth: 130, editIconWidth: 30,),
                  SizedBox(height: 40,),
                  CollapsibleField(
                    title: "Account Info",
                    type: "Arrow",
                    child: Column(
                      children: [
                        CustomInputField(
                          label: "Account Name",
                          textController: usernameController,
                        ),
                        SizedBox(height: 20,),
                        CustomTextareaField(
                          label: "Bio(optional)", 
                          maxLength: 60,
                          height: 100,
                          controller: bioController,
                        ),
                        // custom radius
                          const SizedBox(height: 10),

                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [

                              GestureDetector(
                                onTap: () {
                                  setState(() {
                                    selectedGender = Gender.female;
                                  });
                                  _checkForChanges();
                                },
                                child: Padding(
                                  padding: const EdgeInsets.symmetric(
                                    vertical: 10,
                                    horizontal: 40,
                                  ),
                                  child: Row(
                                    children: [
                                      Text(
                                        "Female",
                                        style: GoogleFonts.breeSerif(
                                          fontSize: 13,
                                        ),
                                      ),

                                      const SizedBox(width: 10),

                                      CustomRadio(
                                        selected: selectedGender == Gender.female,
                                        size: 20,
                                        onTap: () {
                                          setState(() {
                                            selectedGender = Gender.female;
                                          });
                                          _checkForChanges();
                                        },
                                      ),
                                    ],
                                  ),
                                ),
                              ),

                              GestureDetector(
                                onTap: () {
                                  setState(() {
                                    selectedGender = Gender.male;
                                  });
                                  _checkForChanges();
                                },
                                child: Padding(
                                  padding: const EdgeInsets.symmetric(
                                    vertical: 10,
                                    horizontal: 40,
                                  ),
                                  child: Row(
                                    children: [
                                      Text(
                                        "Male",
                                        style: GoogleFonts.breeSerif(
                                          fontSize: 13,
                                        ),
                                      ),

                                      const SizedBox(width: 10),

                                      CustomRadio(
                                        selected: selectedGender == Gender.male,
                                        size: 20,
                                        onTap: () {
                                          setState(() {
                                            selectedGender = Gender.male;
                                          });
                                          _checkForChanges();
                                        },
                                      ),
                                    ],
                                  ),
                                ),
                              ),


                            ],
                          ),
                      ],
                    ),
                  ),
                  SettingsListItem(
                    title: "Connect to Goodreads",
                    onPressed: (){
                      // Navigator.push(context, 
                      //   MaterialPageRoute(builder: 
                      //     (context) => AnnouncementsPage()));
                    },
                  ),
                  SettingsListItem(
                    title: "Share Account Link",
                    onPressed: (){
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(
                          content: Text("Copied",
                          style: GoogleFonts.figtree(
                            color: Colors.white,
                          ),
                          ),
                          backgroundColor: Color(0xFFE74265),
                        )
                      );
                    },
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
                    title: "Log Out",
                    onPressed: (){
                      // add function when this is pressed
                      SignOut();
                      // Navigator.push(context, 
                      //   MaterialPageRoute(builder: 
                      //     (context) => AnnouncementsPage()));
                      // Navigator.push(context, MaterialPageRoute(builder: (context) => LoginPage()));
                    },
                  ),

                  Padding(padding: EdgeInsetsGeometry.only(right: 30, left: 30),
                  child: Footer(
                      description: "If you choose to delete this account, you will lose access to your bookclubs, friends etc.",
                      link: "Delete Account Permenantly",
                      spacing: 22,
                      onTap: () {},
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
              await Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (context) => const AccountDetailsPage(),
                ),
              );

              loadProfile();
            },
            icon: 'assets/svgs/check.svg',
            onIconPressed: changesDetected ? _saveChanges : null,
            iconOpacity: changesDetected ? 1.0 : 0.0,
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