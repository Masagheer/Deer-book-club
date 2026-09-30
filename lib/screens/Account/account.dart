import 'dart:io';

import 'package:deer_bookclub_app/controllers/library_edit_controller.dart';
import 'package:deer_bookclub_app/screens/homepage.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'account_settings.dart';
import 'package:deer_bookclub_app/widgets/curved_navbar_controller.dart';
import 'package:deer_bookclub_app/widgets/headers/go_back_header_tab.dart';
import 'package:deer_bookclub_app/widgets/tiles/stat_item.dart';
import 'package:deer_bookclub_app/services/network_guard.dart';
import 'package:deer_bookclub_app/services/profile_cache_service.dart';
import 'package:deer_bookclub_app/screens/bookclub/bookclub_details_page.dart';
import 'package:url_launcher/url_launcher.dart';
// import 'package:deer_bookclub_app/widgets/buttons/Invite_link.dart';
// import 'package:deer_bookclub_app/widgets/headers/footer.dart';

class AccountDetailsPage extends StatefulWidget{
  const AccountDetailsPage({
    super.key,
  });

  @override
  State<AccountDetailsPage> createState() => _AccountDetailsState();
}

class _AccountDetailsState extends State<AccountDetailsPage>{
  String? created_at;
  String? bio;
  int selectedIndex = 1;
  String? username;
  String? avatarUrl;
  String? avatarFilePath;
  // final username = Supabase.instance.client.auth.currentUser?.userMetadata?['username'];
  // final userEmail = Supabase.instance.client.auth.currentUser?.userMetadata?['email'];
  String? userEmail;
  String? goodreadsUrl;

  List<Map<String, dynamic>> bookclubJoined = [];

  @override
  void initState(){
    super.initState();

    print('🔥 initState called');
    loadProfile();
  }

  Future<void> loadProfile() async {
    final user = Supabase.instance.client.auth.currentUser;

    if (user == null) {
      print("NO USER");
      return;
    }

    print("ACCOUNT USER ID: ${user.id}");

    var profile = await ProfileCacheService.load(user.id);
    if (profile == null) {
      final online = await NetworkGuard.hasInternet;
      if (online) {
        profile = await Supabase.instance.client
            .from('profiles')
            .select()
            .eq('id', user.id)
            .single();
        profile['email'] = user.email;
        await ProfileCacheService.save(user.id, profile);
        print("ACCOUNT PROFILE: loaded from Supabase and cached");
      }
    } else {
      print("ACCOUNT PROFILE: loaded from local cache");
    }

      // --------------------------------------------------
      // LOAD BOOKCLUBS USER IS IN
      // --------------------------------------------------

      List<Map<String, dynamic>> loadedBookclubs = [];

      try {
        final membershipResponse = await Supabase.instance.client
            .from('bookclub_members')
            .select('bookclub_id')
            .eq('user_id', user.id)
            .eq('status', 'active');

        final bookclubIds = (membershipResponse as List)
            .map((membership) => membership['bookclub_id'] as String)
            .toList();

        if (bookclubIds.isNotEmpty) {
          final bookclubResponse = await Supabase.instance.client
              .from('bookclubs')
              .select('id, name, bio, image_url, owner_id, created_at')
              .inFilter('id', bookclubIds);

          loadedBookclubs = List<Map<String, dynamic>>.from(
            bookclubResponse,
          );
        }

        print("📚 USER BOOKCLUBS: $loadedBookclubs");
      } catch (error) {
        print("❌ FAILED TO LOAD USER BOOKCLUBS: $error");
      }
    final loadedProfile = profile;
    final loadedAvatarUrl = loadedProfile?['avatar_url'] as String?;
    final loadedAvatarFilePath = loadedAvatarUrl == null || loadedAvatarUrl.isEmpty
      ? null
      : await ProfileCacheService.cacheAvatarFromUrl(user.id, loadedAvatarUrl);

    if (!mounted) return;

    setState(() {
      created_at = loadedProfile?['created_at'];
      username = loadedProfile?['username'];
      bio = loadedProfile?['bio'];
      avatarUrl = loadedAvatarUrl;
      avatarFilePath = loadedAvatarFilePath;
      userEmail = loadedProfile?['email'] as String? ?? user.email;
      goodreadsUrl = loadedProfile?['goodreads_url'] as String?;
      bookclubJoined = loadedBookclubs;
      print("GOODREADS FROM PROFILE: ${loadedProfile?['goodreads_url']}");
    });
  }

  String formatDate(String date){
    // fetch month
    final month = date.substring(5, 7);
    // fetch day
    final day = date.substring(8, 10);
    String? month_string;

    switch (month){
      case '01': 
        month_string = "Jan";
        break;
      case '02':
        month_string = "Feb";
        break;
      case '03':
        month_string = "Mar";
        break;
      case '04':
        month_string = "Apr";
        break;
      case '05':
        month_string = "May";
        break;
      case '06':
        month_string = "Jun";
        break;
      case '07':
        month_string = "Jul";
        break;
      case '08':
        month_string = "Aug";
        break;
      case '09':
        month_string = "Sep";
        break;
      case '10':
        month_string = "Oct";
        break;
      case '11':
        month_string = "Nov";
        break;
      case '12':
        month_string = "Dec";
        break;
    }

    return "${day} ${month_string}";
  }
  
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      body: Stack(
        children: [

          // SCROLLABLE CONTENT
          SafeArea(
            child: SingleChildScrollView(
              padding: const EdgeInsets.only(
                top: 70,
                left: 24,
                right: 24,
                bottom: 140,
              ),

              child: Column(
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [

                  AccountBasicInfoCard(
                    username: username ?? '',
                    email: userEmail ?? '',
                    bio: bio,
                    avatarUrl: avatarUrl,
                    avatarFilePath: avatarFilePath,
                  ),

                  // STATS ROW
                  Row(
                    mainAxisAlignment:
                        MainAxisAlignment.spaceEvenly,

                    children: [

                      StatItem(
                        number: formatDate(created_at ?? ""),
                        label: "Joined",
                      ),

                      StatItem(
                        number: "249",
                        label: "Books",
                      ),

                      if (goodreadsUrl != null && goodreadsUrl!.isNotEmpty)
                        GestureDetector(
                          onTap: () async {
                            final url = Uri.parse(goodreadsUrl!);

                            try {
                              await launchUrl(
                                url,
                                mode: LaunchMode.externalApplication,
                              );
                            } catch (e) {
                              print("Could not open Goodreads: $e");
                            }
                          },
                          child: Image.asset(
                            'assets/goodreads.png',
                            width: 35,
                            height: 35,
                          ),
                        ),
                    ],
                  ),

                  const SizedBox(height: 15),

                  Divider(
                    color: Colors.black.withOpacity(0.1),
                  ),

                  // bookclubs
                  const SizedBox(height: 20),

                  Text("Bookclubs Joined"),

                  const SizedBox(height: 20),

                  if (bookclubJoined.isEmpty)
                    const Text("No bookclubs joined yet.")
                  else
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 20),
                      child: Center(
                        child: Wrap(
                          alignment: WrapAlignment.center,
                          spacing: 20,
                          runSpacing: 20,
                          children: bookclubJoined.map((bookclub) {
                            return GestureDetector(
                              onTap: () {
                                Navigator.push(
                                  context,
                                  MaterialPageRoute(
                                    builder: (context) => BookclubDetailsPage(bookclubId: bookclub['id']),
                                  ),
                                );
                                print("OPENING BOOKCLUB: ${bookclub['id']}");
                              },
                              child: BookclubThumbnail(
                                imageUrl: bookclub['image_url'] ?? '',
                                bookclubName: bookclub['name'] ?? 'Unnamed',
                              ),
                            );
                          }).toList(),
                        ),
                      ),
                    ),

                  // Footer(
                  //   description: "If you choose to delete this account, you will lose access to your bookclubs, friends etc.",
                  //   link: "Delete Account Permenantly",
                  //   spacing: 22,
                  //   onTap: () {},
                  // ),
                  
                ],
              ),
            ),
          ),

          // Navbar
          CurvedNavbar(
            controller: LibraryEditController(),
            selectedIndex: selectedIndex, 
            onChanged: (index) {
              setState(() {
                selectedIndex = index;
              });
            },
            onUploadBook: () {
              
            },
          ),

          // HEADER
          GoBackHeaderTab(
            pageName: "Account",
            goBackLabel: "Go Back",
            onPressed: () {
              // Navigator.pop(context);
              Navigator.push(context, MaterialPageRoute(builder: (context) => HomePage()));
            },
            icon: 'assets/svgs/gear.svg',
            onIconPressed: () async {
              final online = await NetworkGuard.ensureOnline(
                context,
                message: 'You\'re not connected to the internet.',
              );

              if (!online || !context.mounted) {
                return;
              }

              await Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (context) => const AccountSettingsPage(),
                ),
              );

              loadProfile();
            },
          ),
        ],
      ),
    );
  }
}

class AccountBasicInfoCard extends StatelessWidget{
  final String username;
  final String email;
  final String? bio;
  final String? avatarUrl;
  final String? avatarFilePath;

  const AccountBasicInfoCard({
    super.key,
    required this.username,
    required this.email,
    this.bio,
    this.avatarUrl,
    this.avatarFilePath,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        // COVER IMAGE
        Container(
          width: 100,
          height: 100,
          decoration: const BoxDecoration(
            shape: BoxShape.circle,
          ),
          clipBehavior: Clip.antiAlias,
          child: avatarFilePath != null && File(avatarFilePath!).existsSync()
              ? Image.file(
                  File(avatarFilePath!),
                  fit: BoxFit.cover,
                  errorBuilder: (_, __, ___) => Image.asset(
                    'assets/pfp.png',
                    fit: BoxFit.cover,
                  ),
                )
              : avatarUrl != null && avatarUrl!.isNotEmpty
              ? Image.network(
                  avatarUrl!,
                  fit: BoxFit.cover,
                  errorBuilder: (_, __, ___) => Image.asset(
                    'assets/pfp.png',
                    fit: BoxFit.cover,
                  ),
                )
              : Image.asset(
                  'assets/pfp.png',
                  fit: BoxFit.cover,
                ),
        ),

        const SizedBox(height: 12),

        // TITLE
        Text(
          username,
          style: GoogleFonts.breeSerif(
            fontSize: 18,
            color: Colors.black,
          ),
        ),

        const SizedBox(height: 2),

        // CREATOR
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [

            // CircleAvatar(
            //   radius: 12,
            //   backgroundImage:
            //       AssetImage('assets/pfp.png'),
            // ),

            // const SizedBox(width: 8),

            Text(
              email,
              style: GoogleFonts.breeSerif(
                fontSize: 12,
              ),
            ),

            // const SizedBox(width: 6),

            // SvgPicture.asset(
            //   "assets/svgs/badge.svg",
            //   width: 12,
            // ),
          ],
        ),

        const SizedBox(height: 30),

        // BIO
        Padding(
          padding:
              const EdgeInsets.symmetric(horizontal: 18),

          child: Text(
            bio ?? '',
            textAlign: TextAlign.center,
            style: GoogleFonts.breeSerif(
              fontSize: 12,
              color: Colors.black,
            ),
          ),
        ),

        const SizedBox(height: 30),

        // INVITE LINK
        // InviteLink(),

        // const SizedBox(height: 20),
      ],
    );
  }

}

class BookclubThumbnail extends StatelessWidget{
  final String imageUrl;
  final String bookclubName;

  const BookclubThumbnail({
    required this.imageUrl,
    required this.bookclubName,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        // COVER IMAGE
        Container(
          width: 50,
          height: 50,
          decoration: const BoxDecoration(
            shape: BoxShape.circle,
          ),
          clipBehavior: Clip.antiAlias,
          child: imageUrl != null 
          ?
          Image.network(
            imageUrl,
            fit: BoxFit.cover,
          )
          :
          Image.asset(
            'assets/default_bookclub.png',
            fit: BoxFit.cover,
          ),
        ),

        const SizedBox(height: 12),

        // TITLE
        Text(
          bookclubName,
          style: GoogleFonts.breeSerif(
            fontSize: 12,
            color: Colors.black,
          ),
        ),
      ],
    );
  }
}