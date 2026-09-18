import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'bookclub_settings_page.dart';
import 'current_book_page.dart';
import 'votes_page.dart';
import 'past_books.dart';
import 'bookclubs_page.dart';

import 'package:deer_bookclub_app/widgets/curved_navbar_controller.dart';
import 'package:deer_bookclub_app/controllers/library_edit_controller.dart';
import 'package:deer_bookclub_app/widgets/headers/go_back_header_tab.dart';
import 'package:deer_bookclub_app/widgets/tiles/stat_item.dart';
import 'package:deer_bookclub_app/widgets/cards/announcement_card.dart';
import 'package:deer_bookclub_app/widgets/cards/book_poll_carrd.dart';
import 'package:deer_bookclub_app/widgets/headers/section_header.dart';
import 'package:deer_bookclub_app/widgets/popups/bookclub_popup.dart';
import 'package:deer_bookclub_app/widgets/buttons/Invite_link.dart';
import 'package:deer_bookclub_app/widgets/headers/footer.dart';
import 'package:deer_bookclub_app/widgets/cards/book_thumbnail.dart';

class BookclubDetailsPage extends StatefulWidget {
  final String bookclubId;

  const BookclubDetailsPage({
    super.key,
    required this.bookclubId,
  });

  @override
  State<BookclubDetailsPage> createState() => _BookclubDetailsState();
}

class _BookclubDetailsState extends State<BookclubDetailsPage> {
  int selectedIndex = 1;

  final LibraryEditController _editController =
      LibraryEditController();

  final supabase = Supabase.instance.client;

  Map<String, dynamic>? bookclub;

  String? ownerUsername;
  String? ownerAvatarUrl;
  int memberCount = 0;

  bool isLoading = true;
  bool canEdit = false;
  bool bookclubWasUpdated = false;

  bool rules_enabled = false;

  @override
  void initState() {
    super.initState();

    fetchBookclub();

    // WidgetsBinding.instance.addPostFrameCallback((_) {
    //   if (mounted) {
    //     showBookclubRulesPopup(context);
    //   }
    // });
  }

  Future<void> deleteBookclub(String bookclubId) async {
    final response = await Supabase.instance.client.functions.invoke(
      'delete-bookclub',
      body: {
        'bookclubId': bookclubId,
      },
    );

    if (response.status != 200) {
      throw Exception(
        response.data?['error'] ?? 'Failed to delete bookclub',
      );
    }

    if (!mounted) return;

    Navigator.pop(context, true);
  }

  @override
  void dispose() {
    _editController.dispose();
    super.dispose();
  }

  Future<void> fetchBookclub() async {
    try {
      final user = supabase.auth.currentUser;

      if (user == null) {
        if (!mounted) return;

        setState(() {
          isLoading = false;
        });

        return;
      }

      // ---------------------------------------------------------
      // GET BOOKCLUB
      // ---------------------------------------------------------

      final clubResponse = await supabase
          .from('bookclubs')
          .select(
            'id, name, bio, image_url, owner_id, created_at, rules_enabled, rules',
          )
          .eq('id', widget.bookclubId)
          .maybeSingle();

      if (clubResponse == null) {
        debugPrint('Bookclub not found.');

        if (!mounted) return;

        setState(() {
          isLoading = false;
        });

        return;
      }

      // ---------------------------------------------------------
      // GET CURRENT USER'S ROLE
      // ---------------------------------------------------------

      final membershipResponse = await supabase
          .from('bookclub_members')
          .select('role')
          .eq('bookclub_id', widget.bookclubId)
          .eq('user_id', user.id)
          .eq('status', 'active')
          .maybeSingle();

      final String? role =
          membershipResponse?['role'] as String?;

      final bool userCanEdit =
          role == 'owner' || role == 'admin';

      // ---------------------------------------------------------
      // GET MEMBER COUNT
      // ---------------------------------------------------------

      final memberCountResponse = await supabase
          .from('bookclub_members')
          .select('user_id')
          .eq('bookclub_id', widget.bookclubId)
          .eq('status', 'active');

      final int totalMembers =
          (memberCountResponse as List).length;

      // ---------------------------------------------------------
      // GET OWNER PROFILE
      // ---------------------------------------------------------

      final ownerId = clubResponse['owner_id'] as String;

      final ownerResponse = await supabase
          .from('profiles')
          .select('username, avatar_url')
          .eq('id', ownerId)
          .maybeSingle();

      if (!mounted) return;

      setState(() {
        bookclub = Map<String, dynamic>.from(clubResponse);

        ownerUsername =
            ownerResponse?['username'] as String?;

        ownerAvatarUrl =
            ownerResponse?['avatar_url'] as String?;

        memberCount = totalMembers;

        canEdit = userCanEdit;

        isLoading = false;
        rules_enabled = bookclub!['rules_enabled'];
        print(
          "BOOKCLUB LOADED: ${bookclub}"
        );
      });
    } on PostgrestException catch (error) {
      debugPrint(
        'Failed to fetch bookclub: ${error.message}',
      );

      if (!mounted) return;

      setState(() {
        isLoading = false;
      });
    } catch (error) {
      debugPrint(
        'Failed to fetch bookclub: $error',
      );

      if (!mounted) return;

      setState(() {
        isLoading = false;
      });
    }

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted && bookclub != null && rules_enabled == true) {
        showBookclubRulesPopup(context);
      }
    });
  }

  String formatCreatedDate(String? dateString) {
    if (dateString == null) {
      return '-';
    }

    try {
      final date = DateTime.parse(dateString);

      return '${date.day} ${_monthName(date.month)}';
    } catch (_) {
      return '-';
    }
  }

  String _monthName(int month) {
    const months = [
      'Jan',
      'Feb',
      'Mar',
      'Apr',
      'May',
      'Jun',
      'Jul',
      'Aug',
      'Sep',
      'Oct',
      'Nov',
      'Dec',
    ];

    return months[month - 1];
  }

  // ================================================================
  // DELETE BOOKCLUB POPUP
  // ================================================================

  void showDeleteBookclubPopup(BuildContext context) {
    final String imageUrl = bookclub!['image_url'];
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (context) {
        return BookclubLeavePopup(
          imageUrl: imageUrl,
          question:
              "Are you sure you wanna delete this bookclub?",
          firstButtonText: "Delete Bookclub",
          secondButtonText: "Cancel",
          firstButtonOnPressed: () async {
            try{
              await deleteBookclub(widget.bookclubId);
              Navigator.push(context, MaterialPageRoute(builder: ((context) => BookclubPage())));
            } catch (error){
              debugPrint('failed to delete bookclub because of ${error}');
            }
          },
          secondButtonOnPressed: () {
            Navigator.pop(context);
          },
        );
      },
    );
  }

  // ================================================================
  // RULES POPUP
  // ================================================================

  void showBookclubRulesPopup(BuildContext context) {
    final String imageUrl = bookclub!['image_url'];
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (context) {
        return BookclubRulesPopup(
          imageUrl: imageUrl, 
          rules: List<String>.from(bookclub!['rules'] ?? [])
        );
      },
    );
  }

  // ================================================================
  // LEAVE BOOKCLUB POPUP
  // ================================================================

  void showBookclubPopup(BuildContext context) {
    final String imageUrl = bookclub!['image_url'];
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (context) {
        return BookclubLeavePopup(
          question:
              "Are you sure you wanna leave this bookclub?",
          firstButtonText: "Leave Bookclub",
          secondButtonText: "Stay in Bookclub",
          firstButtonOnPressed: () {},
          secondButtonOnPressed: () {},
          imageUrl: imageUrl,
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return LibraryEditScope(
      controller: _editController,
      child: Scaffold(
        backgroundColor: Colors.white,
        body: Stack(
          children: [
            SafeArea(
              child: isLoading
                  ? const Center(
                      child: CircularProgressIndicator(),
                    )
                  : bookclub == null
                      ? Center(
                          child: Text(
                            'Bookclub not found.',
                            style: GoogleFonts.figtree(
                              fontSize: 14,
                            ),
                          ),
                        )
                      : SingleChildScrollView(
                          padding: const EdgeInsets.only(
                            top: 70,
                            left: 24,
                            right: 24,
                            bottom: 140,
                          ),
                          child: Column(
                            crossAxisAlignment:
                                CrossAxisAlignment.center,
                            children: [
                              // ------------------------------------------------
                              // BASIC BOOKCLUB INFO
                              // ------------------------------------------------

                              BookclubBasicInfoCard(
                                bookclubName:
                                    bookclub!['name'] as String,
                                bookclubBio:
                                    bookclub!['bio'] as String?,
                                imageUrl:
                                    bookclub!['image_url'] as String?,
                                ownerUsername:
                                    ownerUsername,
                                ownerAvatarUrl:
                                    ownerAvatarUrl,
                              ),

                              // ------------------------------------------------
                              // STATS
                              // ------------------------------------------------

                              Row(
                                mainAxisAlignment:
                                    MainAxisAlignment.spaceEvenly,
                                children: [
                                  const StatItem(
                                    number: "0",
                                    label: "Completed",
                                  ),

                                  StatItem(
                                    number:
                                        memberCount.toString(),
                                    label: "Members",
                                  ),

                                  StatItem(
                                    number: formatCreatedDate(
                                      bookclub!['created_at']
                                          as String?,
                                    ),
                                    label: "Created",
                                  ),
                                ],
                              ),

                              const SizedBox(height: 15),

                              Divider(
                                color:
                                    Colors.black.withOpacity(0.1),
                              ),

                              const SizedBox(height: 15),

                              // ------------------------------------------------
                              // CURRENT BOOK
                              // ------------------------------------------------

                              SectionHeader(
                                title: "Current Book",
                                action: "View More",
                                onTap: () {
                                  Navigator.push(
                                    context,
                                    MaterialPageRoute(
                                      builder: (context) =>
                                          CurrentBookPage(),
                                    ),
                                  );
                                },
                              ),

                              const SizedBox(height: 20),

                              BookThumbnail(
                                bookPath: "",
                                bookTitle: "One Dark Window",
                                bookAuthor: "Rachel Gillig",
                                bookCoverURL:
                                    "assets/bookcover.png",
                                bookSize: "large",
                                progress: 0.5,
                                onClick: () {},
                              ),

                              const SizedBox(height: 24),

                              // ------------------------------------------------
                              // ANNOUNCEMENTS
                              // ------------------------------------------------

                              SectionHeader(
                                title: "Announcements",
                                action: "View All",
                                onTap: () {},
                              ),

                              const SizedBox(height: 18),

                              AnnouncementCard(
                                title:
                                    "Meeting this Friday at 7pm",
                                message:
                                    "Read until Chapter 6 by next week. Discussion on Whatsapp",
                                date: "21/2/2025",
                                time: "07: 00 PM",
                              ),

                              const SizedBox(height: 0),

                              AnnouncementCard(
                                title:
                                    "We’re extending the deadline",
                                message: "Thats it folks",
                                date: "21/2/2025",
                                time: "07: 00 PM",
                              ),

                              const SizedBox(height: 24),

                              // ------------------------------------------------
                              // BOOK POLL
                              // ------------------------------------------------

                              SectionHeader(
                                title: "Book Poll",
                                action: "View Votes",
                                onTap: () {
                                  Navigator.push(
                                    context,
                                    MaterialPageRoute(
                                      builder: (context) =>
                                          VotesPage(),
                                    ),
                                  );
                                },
                              ),

                              const SizedBox(height: 20),

                              PollCard(),

                              const SizedBox(height: 0),

                              PollCard(),

                              const SizedBox(height: 20),

                              // ------------------------------------------------
                              // PAST BOOKS
                              // ------------------------------------------------

                              SectionHeader(
                                title: "Past Books",
                                action: "View All",
                                onTap: () {
                                  Navigator.push(
                                    context,
                                    MaterialPageRoute(
                                      builder: (context) =>
                                          PastBooksPage(),
                                    ),
                                  );
                                },
                              ),

                              const SizedBox(height: 20),

                              Row(
                                mainAxisAlignment:
                                    MainAxisAlignment.start,
                                children: [
                                  BookThumbnail(
                                    bookPath: "",
                                    bookTitle:
                                        "House Of Hollow",
                                    bookAuthor:
                                        "Rachel Gillig",
                                    bookCoverURL:
                                        "assets/bookcover4.png",
                                    starRating: "4.3",
                                    bookSize: "small",
                                    onClick: () {},
                                  ),

                                  const SizedBox(width: 7),

                                  BookThumbnail(
                                    bookPath: "",
                                    bookTitle: "The Likeness",
                                    bookAuthor:
                                        "Tana French",
                                    bookCoverURL:
                                        "assets/bookcover.png",
                                    starRating: "4.3",
                                    bookSize: "small",
                                    onClick: () {},
                                  ),

                                  const SizedBox(width: 7),

                                  BookThumbnail(
                                    bookPath: "",
                                    bookTitle:
                                        "House Of Hollow",
                                    bookAuthor:
                                        "Rachel Gillig",
                                    bookCoverURL:
                                        "assets/bookcover2.png",
                                    starRating: "4.3",
                                    bookSize: "small",
                                    onClick: () {},
                                  ),
                                ],
                              ),

                              const SizedBox(height: 15),

                              Divider(
                                color:
                                    Colors.black.withOpacity(0.1),
                              ),

                              const SizedBox(height: 10),

                              // ------------------------------------------------
                              // RULES
                              // ------------------------------------------------

                              GestureDetector(
                                onTap: () {
                                  showBookclubRulesPopup(
                                    context,
                                  );
                                },
                                child: Row(
                                  mainAxisAlignment:
                                      MainAxisAlignment.spaceBetween,
                                  children: [
                                    Row(
                                      children: [
                                        SvgPicture.asset(
                                          "assets/svgs/badge.svg",
                                          width: 13,
                                        ),
                                        const SizedBox(width: 10),
                                        Text(
                                          "Bookclub Rules",
                                          style:
                                              GoogleFonts.breeSerif(
                                            fontSize: 14,
                                          ),
                                        ),
                                      ],
                                    ),
                                    const Icon(
                                      Icons
                                          .arrow_forward_ios_rounded,
                                      size: 18,
                                      color: Color(0xFFE74265),
                                    ),
                                  ],
                                ),
                              ),

                              // ------------------------------------------------
                              // LEAVE BOOKCLUB
                              // ------------------------------------------------

                              canEdit ?
                              Footer(
                                description:
                                    "Deleting the Bookclub will delete everything related to the bookclub including the books, book progress, and discussions.",
                                link: "Delete Bookclub",
                                spacing: 10,
                                onTap: () {
                                  showDeleteBookclubPopup(
                                    context,
                                  );
                                },
                              )
                              :
                              Footer(
                                description:
                                    "Leaving the Bookclub will remove everything related to the bookclub including the books, book progress, and discussions.",
                                link: "Leave Bookclub",
                                spacing: 10,
                                onTap: () {
                                  showBookclubPopup(
                                    context,
                                  );
                                },
                              )
                              ,
                            ],
                          ),
                        ),
            ),

            // ------------------------------------------------
            // NAVBAR
            // ------------------------------------------------

            CurvedNavbar(
              selectedIndex: selectedIndex,
              onChanged: (index) {
                setState(() {
                  selectedIndex = index;
                });
              },
              onUploadBook: () {},
              controller: _editController,
            ),

            // ------------------------------------------------
            // HEADER
            // ------------------------------------------------

            GoBackHeaderTab(
              pageName: "Bookclub Details",
              goBackLabel: "Go Back",
              onPressed: () {
                Navigator.pop(context, bookclubWasUpdated);
              },

              // Only owner/admin can edit.
              icon: canEdit
                  ? 'assets/svgs/edit_pen.svg'
                  : null,

              onIconPressed: canEdit
                ? () async {
                    final result = await Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (context) => BookclubSettingsPage(
                          bookclubId: widget.bookclubId,
                        ),
                      ),
                    );

                    if (!mounted) return;

                    if (result == 'updated') {
                      // Re-fetch the bookclub so the new
                      // name and bio appear immediately.
                      await fetchBookclub();

                      // Remember that something changed so
                      // BookclubPage can refresh when we go back.
                      setState(() {
                        bookclubWasUpdated = true;
                      });
                    }

                    if (result == 'deleted') {
                      // Bookclub was deleted.
                      // Tell BookclubPage to refresh.
                      Navigator.pop(context, true);
                    }
                  }
                : null,
            ),
          ],
        ),
      ),
    );
  }
}

// ================================================================
// BASIC BOOKCLUB INFO CARD
// ================================================================

class BookclubBasicInfoCard extends StatelessWidget {
  final String bookclubName;
  final String? bookclubBio;
  final String? imageUrl;
  final String? ownerUsername;
  final String? ownerAvatarUrl;

  const BookclubBasicInfoCard({
    super.key,
    required this.bookclubName,
    required this.bookclubBio,
    required this.imageUrl,
    required this.ownerUsername,
    required this.ownerAvatarUrl,
  });

  @override
  Widget build(BuildContext context) {
    final bool hasBookclubImage =
        imageUrl != null && imageUrl!.isNotEmpty;

    final bool hasOwnerAvatar =
        ownerAvatarUrl != null &&
        ownerAvatarUrl!.isNotEmpty;

    return Column(
      children: [
        // ------------------------------------------------
        // BOOKCLUB IMAGE
        // ------------------------------------------------

        Container(
          width: 100,
          height: 100,
          decoration: const BoxDecoration(
            shape: BoxShape.circle,
          ),
          clipBehavior: Clip.antiAlias,
          child: hasBookclubImage
              ? Image.network(
                  imageUrl!,
                  fit: BoxFit.cover,
                  errorBuilder:
                      (context, error, stackTrace) {
                    return Image.asset(
                      'assets/default_bookclub.png',
                      fit: BoxFit.cover,
                    );
                  },
                )
              : Image.asset(
                  'assets/default_bookclub.png',
                  fit: BoxFit.cover,
                ),
        ),

        const SizedBox(height: 12),

        // ------------------------------------------------
        // TITLE
        // ------------------------------------------------

        Text(
          bookclubName,
          textAlign: TextAlign.center,
          style: GoogleFonts.breeSerif(
            fontSize: 18,
            color: Colors.black,
          ),
        ),

        const SizedBox(height: 2),

        // ------------------------------------------------
        // OWNER
        // ------------------------------------------------

        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            CircleAvatar(
              radius: 12,
              backgroundImage: hasOwnerAvatar
                  ? NetworkImage(ownerAvatarUrl!)
                  : const AssetImage('assets/pfp.png')
                      as ImageProvider,
            ),

            const SizedBox(width: 8),

            Text(
              ownerUsername ?? "Unknown",
              style: GoogleFonts.breeSerif(
                fontSize: 12,
              ),
            ),

            const SizedBox(width: 6),

            SvgPicture.asset(
              "assets/svgs/badge.svg",
              width: 12,
            ),
          ],
        ),

        const SizedBox(height: 30),

        // ------------------------------------------------
        // BIO
        // ------------------------------------------------

        Padding(
          padding:
              const EdgeInsets.symmetric(horizontal: 18),
          child: Text(
            bookclubBio == null || bookclubBio!.isEmpty
                ? "No bio yet."
                : bookclubBio!,
            textAlign: TextAlign.center,
            style: GoogleFonts.breeSerif(
              fontSize: 12,
              color: Colors.black,
            ),
          ),
        ),

        const SizedBox(height: 0),

        // ------------------------------------------------
        // INVITE LINK
        // ------------------------------------------------

        InviteLink(),

        const SizedBox(height: 20),
      ],
    );
  }
}
