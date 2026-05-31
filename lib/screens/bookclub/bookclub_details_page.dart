import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:google_fonts/google_fonts.dart';
import 'bookclub_settings_page.dart';
import 'package:deer_bookclub_app/widgets/curved_navbar.dart';
import 'package:deer_bookclub_app/widgets/headers/go_back_header_tab.dart';
import 'package:deer_bookclub_app/widgets/tiles/stat_item.dart';
import 'package:deer_bookclub_app/widgets/cards/announcement_card.dart';
import 'package:deer_bookclub_app/widgets/cards/book_poll_carrd.dart';
import 'package:deer_bookclub_app/widgets/headers/section_header.dart';
import 'package:deer_bookclub_app/widgets/cards/past_book.dart';
import 'package:deer_bookclub_app/widgets/popups/bookclub_popup.dart';

class BookclubDetailsPage extends StatefulWidget{
  const BookclubDetailsPage({
    super.key,
  });

  @override
  State<StatefulWidget> createState() => _BookclubDetailsState();
}

class _BookclubDetailsState extends State<StatefulWidget>{
  bool copied = false;
  int selectedIndex = 1;

  @override
  void initState() {
    super.initState();

    WidgetsBinding.instance.addPostFrameCallback((_) {
      showBookclubRulesPopup(context);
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

              child: Column(
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [

                  // COVER IMAGE
                  Container(
                    width: 100,
                    height: 100,
                    decoration: const BoxDecoration(
                      shape: BoxShape.circle,
                    ),
                    clipBehavior: Clip.antiAlias,
                    child: Image.asset(
                      'assets/default_bookclub.png',
                      fit: BoxFit.cover,
                    ),
                  ),

                  const SizedBox(height: 12),

                  // TITLE
                  Text(
                    "Deer Bookclub",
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

                      CircleAvatar(
                        radius: 12,
                        backgroundImage:
                            AssetImage('assets/pfp.png'),
                      ),

                      const SizedBox(width: 8),

                      Text(
                        "Mehad",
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

                  // BIO
                  Padding(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 18),

                    child: Text(
                      "This is a private bookclub so please dont dm me <3",
                      textAlign: TextAlign.center,
                      style: GoogleFonts.breeSerif(
                        fontSize: 12,
                        color: Colors.black,
                      ),
                    ),
                  ),

                  const SizedBox(height: 0),

                  // INVITE LINK
                  GestureDetector(
                    onTap: () {
                      setState(() {
                        copied = true;

                        // snackbar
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
                      });
                    },

                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [

                        Text(
                          "Invite Members via Link",
                          style: GoogleFonts.figtree(
                            fontSize: 13,
                            color: const Color(0xFFE74265),
                            decoration: TextDecoration.underline,
                            decorationColor:
                                const Color(0xFFE74265),
                          ),
                        ),

                        const SizedBox(width: 7),

                        copied
                        ? Icon(
                          Icons.done_all_rounded,
                          color: Color(0xFFE74265),
                          size: 17,
                        )
                      : Icon(
                          Icons.content_copy_rounded,
                          color: Color(0xFFE74265),
                          size: 17,
                        ),
                      ],
                    ),
                  ),

                  const SizedBox(height: 20),

                  // STATS ROW
                  Row(
                    mainAxisAlignment:
                        MainAxisAlignment.spaceEvenly,

                    children: [

                      StatItem(
                        number: "2",
                        label: "Completed",
                      ),

                      StatItem(
                        number: "14",
                        label: "Members",
                      ),

                      StatItem(
                        number: "1 Oct",
                        label: "Created",
                      ),
                    ],
                  ),

                  const SizedBox(height: 15),

                  Divider(
                    color: Colors.black.withOpacity(0.1),
                  ),

                  const SizedBox(height: 15),

                  // CURRENT BOOK HEADER
                  SectionHeader(
                    title: "Current Book",
                    action: "View More",
                    onTap: (){},
                  ),

                  const SizedBox(height: 20),

                  // CURRENT BOOK
                  Column(
                    children: [

                      Container(
                        width: 130,
                        height: 202,
                        clipBehavior: Clip.antiAlias,
                        decoration: BoxDecoration(
                          borderRadius:
                              BorderRadius.circular(10),
                        ),

                        child: Image.asset(
                          'assets/bookcover.png',
                          fit: BoxFit.cover,
                        ),
                      ),

                      const SizedBox(height: 5),

                      Text(
                        "One Dark Window",
                        style: GoogleFonts.breeSerif(
                          fontSize: 13,
                        ),
                      ),

                      Text(
                        "Rachel Gillig",
                        style: GoogleFonts.figtree(
                          fontSize: 11,
                          color: Color(0xFFA2A2A2),
                        ),
                      ),
                    ],
                  ),

                  const SizedBox(height: 24),

                  // Divider(
                  //   color: Colors.black.withOpacity(0.1),
                  // ),

                  // const SizedBox(height: 15),

                  // ANNOUNCEMENTS
                  SectionHeader(
                    title: "Announcements",
                    action: "View All",
                    onTap: () {
                      
                    },
                  ),

                  const SizedBox(height: 18),

                  AnnouncementCard(
                    title: "Meeting this Friday at 7pm",
                    message: "Read until Chapter 6 by next week. Discussion on Whatsapp",
                    date: "21/2/2025",
                    time: "07: 00 PM",
                  ),

                  const SizedBox(height: 0),

                  AnnouncementCard(
                    title: "We’re extending the deadline ",
                    message: "Thats it folks",
                    date: "21/2/2025",
                    time: "07: 00 PM",
                  ),

                  const SizedBox(height: 24),

                  // Divider(
                  //   color: Colors.black.withOpacity(0.08),
                  // ),

                  // const SizedBox(height: 24),

                  // BOOK POLL
                  SectionHeader(
                    title: "Book Poll",
                    action: "View Votes",
                    onTap: () {
                      
                    },
                  ),

                  const SizedBox(height: 20),

                  PollCard(),

                  const SizedBox(height: 0),

                  PollCard(),

                  // const SizedBox(height: 15),

                  // Divider(
                  //   color: Colors.black.withOpacity(0.08),
                  // ),

                  const SizedBox(height: 20),

                  // PAST BOOKS
                  SectionHeader(
                    title: "Past Books",
                    action: "View All",
                    onTap: () {
                      
                    },
                  ),

                  const SizedBox(height: 20),

                  Row(
                    mainAxisAlignment:
                        MainAxisAlignment.start,

                    children: [

                      PastBookCard(
                        image: "assets/bookcover4.png",
                        title: "House Of Hollow",
                        author: "Rachel Gillig",
                      ),

                      SizedBox(width: 7,),

                      PastBookCard(
                        image: "assets/bookcover3.png",
                        title: "Rat Queens",
                        author: "Tana French",
                      ),

                      SizedBox(width: 7,),

                      PastBookCard(
                        image: "assets/bookcover5.png",
                        title: "The Likeness",
                        author: "Tana French",
                      ),
                    ],
                  ),

                  const SizedBox(height: 15),

                  Divider(
                    color: Colors.black.withOpacity(0.1),
                  ),

                  const SizedBox(height: 10),

                  // RULES
                  GestureDetector(
                    onTap: () {
                      showBookclubRulesPopup(context);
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
                              style: GoogleFonts.breeSerif(
                                fontSize: 14,
                              ),
                            ),
                          ],
                        ),

                        Icon(
                          Icons.arrow_forward_ios_rounded,
                          size: 18,
                          color: Color(0xFFE74265),
                        ),
                      ],
                    ),
                  ),

                  const SizedBox(height: 35),

                  Text(
                    "Leaving the Bookclub will delete everything related to the bookclub including the books, book progress, and discussions.",
                    textAlign: TextAlign.center,
                    style: GoogleFonts.figtree(
                      fontSize: 13,
                      color: Colors.black,
                    ),
                  ),

                  const SizedBox(height: 22),

                  Text(
                    "Leave Bookclub",
                    style: GoogleFonts.figtree(
                      fontSize: 15,
                      color: Color(0xFFE74265),
                      fontWeight: FontWeight.bold,
                    ),
                  ),

                  const SizedBox(height: 40),
                ],
              ),
            ),
          ),

          // Navbar
          CurvedNavbar(
            selectedIndex: selectedIndex, 
            onChanged: (index) {
              setState(() {
                selectedIndex = index;
              });
            }
          ),

          // HEADER
          GoBackHeaderTab(
            pageName: "Bookclub Details",
            goBackLabel: "Go Back",
            onPressed: () {
              Navigator.pop(context);
            },
            icon: 'assets/svgs/edit_pen.svg',
            onIconPressed: () {
              Navigator.push(context, 
              MaterialPageRoute(builder: (context) => BookclubSettingsPage())
              );
            },
          ),
        ],
      ),
    );
  }
}

void showBookclubRulesPopup(BuildContext context) {
  showModalBottomSheet(
    context: context,
    backgroundColor: Colors.transparent,
    isScrollControlled: true,
    builder: (context) {
      return const BookclubRulesPopup();
    },
  );
}

// void showBookclubRulesPopup(BuildContext context) {
//   showModalBottomSheet(
//     context: context,
//     backgroundColor: Colors.transparent,
//     isScrollControlled: true,
//     builder: (context) {
//       return const BookclubRulesPopup();
//     },
//   );
// }

// class BookclubRulesPopup extends StatelessWidget {
//   const BookclubRulesPopup({super.key});

//   @override
//   Widget build(BuildContext context) {
//     final screenWidth = MediaQuery.of(context).size.width;
//     final headerHeight = screenWidth * (66/402);

//     final List<String> rules = [
//       "Be respectful",
//       "Spoilers must be hidden",
//       "Spoilers must be hidden",
//       "No Bullying",
//     ];

//     return 
//     Stack(
//       children: [
//         // Body
//         Column(
//           mainAxisSize: MainAxisSize.min,
//           children: [

//             // FIXED HEADER AREA
//             SizedBox(
//               height: headerHeight,
//               child: Stack(
//                 clipBehavior: Clip.none,
//                 children: [

//                   Positioned.fill(
//                     child: Image.asset(
//                       'assets/popup-curved-top.png',
//                       fit: BoxFit.fill,
//                     ),
//                   ),
//                 ],
//               ),
//             ),

//             // DYNAMIC BODY
//             Container(
//               width: double.infinity,
//               color: Colors.white,

//               child: Padding(
//                 padding: const EdgeInsets.fromLTRB(
//                   28,
//                   10,
//                   28,
//                   40,
//                 ),
//                   child: Column(
//                     mainAxisSize: MainAxisSize.min,
//                     children: [

//                       Text(
//                         "Bookclub Rules",
//                         style: GoogleFonts.breeSerif(
//                           fontSize: 22,
//                           color: Colors.black,
//                         ),
//                       ),

//                       const SizedBox(height: 34),

//                       ListView.separated(
//                         shrinkWrap: true,
//                         physics: const NeverScrollableScrollPhysics(),
//                         itemCount: rules.length,
//                         separatorBuilder: (_, __) => const SizedBox(height: 18),
//                         itemBuilder: (context, index) {
//                           return Text(
//                             "${index + 1}. ${rules[index]}",
//                             textAlign: TextAlign.center,
//                             style: GoogleFonts.figtree(
//                               fontSize: 14,
//                               color: const Color(0xFFA2A2A2),
//                               height: 1.4,
//                             ),
//                           );
//                         },
//                       ),

//                       const SizedBox(height: 40),

//                       GradientButton(
//                         label: "Done",
//                         onPressed: () => Navigator.pop(context),
//                       ),
//                     ],
//                   ),
//                 ),
//               ),
//             ],
//         ),

//         // Profile Image
//         Positioned(
//           top: 5,
//           left: 0,
//           right: 0,
//           child: Center(
//             child: Container(
//               width: 65,
//               height: 65,
//               decoration: BoxDecoration(
//                 shape: BoxShape.circle,
//                 border: Border.all(color: Colors.white, width: 3),
//               ),
//               child: ClipOval(
//                 child: Image.asset(
//                   'assets/default_bookclub.png',
//                   fit: BoxFit.cover,
//                 ),
//               ),
//             ),
//           ),
//         ),

//         Positioned(
//           top: 52,
//           right: 22,
//           child: GestureDetector(
//             onTap: () => Navigator.pop(context),
//             child: Container(
//               width: 38,
//               height: 38,
//               decoration: const BoxDecoration(
//                 color: Color(0xFFF2F2F2),
//                 shape: BoxShape.circle,
//               ),
//               child: const Icon(
//                 Icons.close,
//                 size: 18,
//                 color: Color(0xFFA2A2A2),
//               ),
//             ),
//           ),
//         ),
//       ],
//     );
//   }
// }
