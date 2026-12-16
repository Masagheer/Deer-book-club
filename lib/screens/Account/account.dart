import 'dart:io';

import 'package:deer_bookclub_app/controllers/library_edit_controller.dart';
import 'package:deer_bookclub_app/screens/homepage.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'account_settings.dart';
import 'package:deer_bookclub_app/widgets/curved_navbar_controller.dart';
import 'package:deer_bookclub_app/widgets/headers/account_header.dart';
import 'package:deer_bookclub_app/services/account_switcher.dart';
import 'package:deer_bookclub_app/widgets/tiles/stat_item.dart';
import 'package:deer_bookclub_app/services/network_guard.dart';
import 'package:deer_bookclub_app/services/profile_cache_service.dart';
import 'package:deer_bookclub_app/screens/bookclub/bookclub_details_page.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:deer_bookclub_app/services/format_date.dart';
import 'package:deer_bookclub_app/widgets/cards/account_widgets.dart';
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
    AccountSwitcher.instance.refreshUnread();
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

              // fades and slides the profile in
              child: TweenAnimationBuilder<double>(
                tween: Tween(begin: 0, end: 1),
                duration: const Duration(milliseconds: 450),
                curve: Curves.easeOutCubic,
                builder: (context, t, child) => Opacity(
                  opacity: t,
                  child: Transform.translate(
                    offset: Offset(0, 16 * (1 - t)),
                    child: child,
                  ),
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
                  bookclubJoined.isNotEmpty ?
                  Column(
                    children: [
                      Text("Bookclubs Joined"),
                      const SizedBox(height: 20),
                    ],
                  ):
                  SizedBox(),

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
          AccountHeader(
            onBack: () {
              Navigator.push(context, MaterialPageRoute(builder: (context) => HomePage()));
            },
            onSettings: () async {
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