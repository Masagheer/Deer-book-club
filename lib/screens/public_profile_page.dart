import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:deer_bookclub_app/screens/bookclub/bookclub_details_page.dart';
import 'package:deer_bookclub_app/widgets/headers/go_back_header_tab.dart';
import 'package:deer_bookclub_app/widgets/tiles/stat_item.dart';
import 'package:deer_bookclub_app/services/format_date.dart';
import 'package:deer_bookclub_app/widgets/cards/account_widgets.dart';

class PublicProfilePage extends StatefulWidget {
  final String userId;
  const PublicProfilePage({super.key, required this.userId});

  @override
  State<PublicProfilePage> createState() => _PublicProfilePageState();
}

class _PublicProfilePageState extends State<PublicProfilePage> {
  Map<String, dynamic>? profile;
  List<Map<String, dynamic>> bookclubJoined = [];
  bool isLoading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final db = Supabase.instance.client;

    Map<String, dynamic>? loadedProfile;
    List<Map<String, dynamic>> loadedClubs = [];

    try {
      final rows = await db.rpc('get_public_profile',
          params: {'p_user_id': widget.userId});
      if ((rows as List).isNotEmpty) {
        loadedProfile = Map<String, dynamic>.from(rows.first as Map);
      }
    } catch (e) {
      debugPrint('PUBLIC PROFILE ERROR: $e');
    }

    try {
      final rows = await db.rpc('get_public_profile_bookclubs',
          params: {'p_user_id': widget.userId});
      loadedClubs = List<Map<String, dynamic>>.from(
          (rows as List).map((r) => Map<String, dynamic>.from(r as Map)));
    } catch (e) {
      debugPrint('PUBLIC PROFILE CLUBS ERROR: $e');
    }

    if (!mounted) return;
    setState(() {
      profile = loadedProfile;
      bookclubJoined = loadedClubs;
      isLoading = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    final p = profile;
    final goodreadsUrl = p?['goodreads_url'] as String?;
    final createdAt = p?['created_at'] as String?;

    return Scaffold(
      backgroundColor: Colors.white,
      body: Stack(
        children: [
          SafeArea(
            child: isLoading
                ? const Center(child: CircularProgressIndicator())
                : p == null
                    ? Center(
                        child: Text('Profile not found.',
                            style: GoogleFonts.figtree()),
                      )
                    : SingleChildScrollView(
                        padding: const EdgeInsets.only(
                            top: 70, left: 24, right: 24, bottom: 40),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.center,
                          children: [
                            AccountBasicInfoCard(
                              username: (p['username'] as String?) ?? '',
                              email: (p['email'] as String?) ?? '',
                              bio: p['bio'] as String?,
                              avatarUrl: p['avatar_url'] as String?,
                              avatarFilePath: null,
                            ),

                            // STATS ROW
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                              children: [
                                StatItem(
                                  number: formatDate(createdAt ?? ""),
                                  label: "Joined",
                                ),
                                if (goodreadsUrl != null &&
                                    goodreadsUrl.isNotEmpty)
                                  GestureDetector(
                                    onTap: () async {
                                      try {
                                        await launchUrl(
                                          Uri.parse(goodreadsUrl),
                                          mode: LaunchMode.externalApplication,
                                        );
                                      } catch (e) {
                                        debugPrint('Could not open Goodreads: $e');
                                      }
                                    },
                                    child: Image.asset('assets/goodreads.png',
                                        width: 35, height: 35),
                                  ),
                              ],
                            ),

                            const SizedBox(height: 15),
                            Divider(color: Colors.black.withOpacity(0.1)),
                            const SizedBox(height: 20),

                            if (bookclubJoined.isEmpty)
                              const Text("No bookclubs joined yet.")
                            else ...[
                              const Text("Bookclubs Joined"),
                              const SizedBox(height: 20),
                              Padding(
                                padding:
                                    const EdgeInsets.symmetric(horizontal: 20),
                                child: Center(
                                  child: Wrap(
                                    alignment: WrapAlignment.center,
                                    spacing: 20,
                                    runSpacing: 20,
                                    children: bookclubJoined.map((club) {
                                      return GestureDetector(
                                        onTap: () => Navigator.push(
                                          context,
                                          MaterialPageRoute(
                                            builder: (_) => BookclubDetailsPage(
                                                bookclubId: club['id']),
                                          ),
                                        ),
                                        child: BookclubThumbnail(
                                          imageUrl:
                                              (club['image_url'] as String?) ?? '',
                                          bookclubName:
                                              (club['name'] as String?) ??
                                                  'Unnamed',
                                        ),
                                      );
                                    }).toList(),
                                  ),
                                ),
                              ),
                            ],
                          ],
                        ),
                      ),
          ),
          GoBackHeaderTab(
            pageName: "Profile",
            goBackLabel: "Go Back",
            onPressed: () => Navigator.pop(context),
          ),
        ],
      ),
    );
  }
}