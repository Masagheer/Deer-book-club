import 'package:deer_bookclub_app/widgets/cards/book_thumbnail.dart';
import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:google_fonts/google_fonts.dart';
import 'bookclub_settings_page.dart';
import 'current_book_page.dart';
import 'package:deer_bookclub_app/widgets/curved_navbar.dart';
import 'package:deer_bookclub_app/widgets/headers/go_back_header_tab.dart';
import 'package:deer_bookclub_app/widgets/tiles/stat_item.dart';
import 'package:deer_bookclub_app/widgets/cards/announcement_card.dart';
import 'package:deer_bookclub_app/widgets/cards/book_poll_carrd.dart';
import 'package:deer_bookclub_app/widgets/headers/section_header.dart';
import 'package:deer_bookclub_app/widgets/popups/bookclub_popup.dart';
import 'package:deer_bookclub_app/widgets/buttons/Invite_link.dart';
import 'package:deer_bookclub_app/widgets/headers/footer.dart';
import 'package:deer_bookclub_app/widgets/cards/members_reading_card.dart';

class BookclubDetailsPage extends StatefulWidget{
  const BookclubDetailsPage({
    super.key,
  });

  @override
  State<StatefulWidget> createState() => _BookclubDetailsState();
}

class _BookclubDetailsState extends State<StatefulWidget>{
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

                  BookclubBasicInfoCard(),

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
                    onTap: (){
                      Navigator.push(context, 
                      MaterialPageRoute(builder: (context) => CurrentBookPage()));
                    },
                  ),

                  const SizedBox(height: 20),

                  // CURRENT BOOK
                  BookThumbnail(
                    bookTitle: "One Dark Window", 
                    bookAuthor: "Rachel Gillig", 
                    bookCoverURL: "assets/bookcover.png",
                    bookSize: "large",
                    progress: 0.5,
                    onClick: () {
                          
                        },
                  ),

                  const SizedBox(height: 24),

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

                  // BOOK POLL
                  SectionHeader(
                    title: "Book Poll",
                    action: "View Votes",
                    onTap: () {
                      Navigator.push(
                        context, MaterialPageRoute(
                          builder: (context) => VotesPage()));
                    },
                  ),

                  const SizedBox(height: 20),
                  PollCard(),
                  const SizedBox(height: 0),
                  PollCard(),
                  const SizedBox(height: 20),

                  // PAST BOOKS
                  SectionHeader(
                    title: "Past Books",
                    action: "View All",
                    onTap: () {
                      Navigator.push(context, 
                        MaterialPageRoute(builder: (context) => 
                          PastBooksPage()));
                    },
                  ),

                  const SizedBox(height: 20),

                  Row(
                    mainAxisAlignment:
                        MainAxisAlignment.start,

                    children: [
                      BookThumbnail(
                        bookTitle: "House Of Hollow",
                        bookAuthor: "Rachel Gillig",
                        bookCoverURL: "assets/bookcover4.png",
                        starRating: "4.3",
                        bookSize: "small",
                        onClick: () {
                          
                        },
                      ),
                      SizedBox(width: 7,),
                      BookThumbnail(
                        bookTitle: "The Likeness",
                        bookAuthor: "Tana French",
                        bookCoverURL: "assets/bookcover.png",
                        starRating: "4.3",
                        bookSize: "small",
                        onClick: () {
                          
                        },
                      ),
                      SizedBox(width: 7,),
                      BookThumbnail(
                        bookTitle: "House Of Hollow",
                        bookAuthor: "Rachel Gillig",
                        bookCoverURL: "assets/bookcover2.png",
                        starRating: "4.3",
                        bookSize: "small",
                        onClick: () {
                          
                        },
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

                  Footer(
                    description: "Leaving the Bookclub will delete everything related to the bookclub including the books, book progress, and discussions.",
                    link: "Leave Bookclub",
                    spacing: 10,
                    onTap: () {
                      showBookclubPopup(context);
                    },
                  ),
                  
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

void showBookclubPopup(BuildContext context) {
  showModalBottomSheet(
    context: context,
    backgroundColor: Colors.transparent,
    isScrollControlled: true,
    builder: (context) {
      return const BookclubLeavePopup();
    },
  );
}

class BookclubBasicInfoCard extends StatelessWidget{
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
        InviteLink(),

        const SizedBox(height: 20),
      ],
    );
  }
}

class VotesPage extends StatelessWidget{

  int members = 5;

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
                        BookThumbnail(
                          bookTitle: "One Dark Window", 
                          bookAuthor: "Rachel Gillig", 
                          bookCoverURL: "assets/bookcover.png",
                          bookSize: "small",
                          onClick: () {
                            
                          },
                        ),
                        SizedBox(height: 50,),
                        // voters
                        MemberManageCard(
                          username: "Mehad", 
                          avatarImage: "assets/pfp.png", 
                          actions: false, 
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
                            badge: false,
                          ),
                          const SizedBox(height: 10),
                          Divider(
                            color: Colors.black.withOpacity(0.05),
                          ),
                        ],

                        SizedBox(height: 50,),

                        BookThumbnail(
                          bookTitle: "One Dark Window", 
                          bookAuthor: "Rachel Gillig", 
                          bookCoverURL: "assets/bookcover.png",
                          bookSize: "small",
                          onClick: () {
                            
                          },

                        ),
                        SizedBox(height: 50,),
                        // voters
                        MemberManageCard(
                          username: "Mehad", 
                          avatarImage: "assets/pfp.png", 
                          actions: false, 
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
                            badge: false,
                          ),
                          const SizedBox(height: 10),
                          Divider(
                            color: Colors.black.withOpacity(0.05),
                          ),
                        ],

                        SizedBox(height: 50,),

                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
          // HEADER
          GoBackHeaderTab(
            pageName: "Book Poll Votes",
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

class PastBooksPage extends StatelessWidget{

  // Past books list
  List<Map<String, String>> pastBooks = [
    {
      "bookTitle": "House of Hollow",
      "bookAuthor": "Rachel Gillig",
      "bookCoverURL": "assets/bookcover4.png",
      "starRating": "4.3",
    },
    {
      "bookTitle": "The Likeness",
      "bookAuthor": "Tana French",
      "bookCoverURL": "assets/bookcover5.png",
      "starRating": "4.3",
    },
  ];

  // BookThumbnail(
  //   bookTitle: "House Of Hollow",
  //   bookAuthor: "Rachel Gillig",
  //   bookCoverURL: "assets/bookcover4.png",
  //   starRating: "4.3",
  //   bookSize: "small",
  // )

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      body: Stack(
        children: [
          SafeArea(
            child: SingleChildScrollView(
              child: Padding(
                padding: EdgeInsetsGeometry.only(top: 75, right: 30, left: 30),
                child: GridView.builder(
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    itemCount: pastBooks.length,

                    gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                      crossAxisCount: 3,
                      crossAxisSpacing: 12,
                      mainAxisSpacing: 20,
                      mainAxisExtent: 230,
                    ), 

                    itemBuilder: (context, index){
                      return BookThumbnail(
                        bookTitle: pastBooks[index]["bookTitle"]!, 
                        bookAuthor: pastBooks[index]["bookAuthor"]!, 
                        bookCoverURL: pastBooks[index]["bookCoverURL"]!,
                        starRating: pastBooks[index]["starRating"],
                        bookSize: "small",
                        onClick: (){
                          Navigator.push(context, 
                            MaterialPageRoute(builder: (context) => 
                              PastBookDetailsPage()));
                        },
                      );
                    }
                ),
              ),
            )
          ),
          // header
          GoBackHeaderTab(
            pageName: "Past Books",
            goBackLabel: "Go Back",
            onPressed: () {
              Navigator.pop(context);
            },
            icon: 'assets/svgs/plus_sign.svg',
            onIconPressed: (){
              
            },
          ),
        ],
      ),
    );
  }
}

class PastBookDetailsPage extends StatefulWidget{
  const PastBookDetailsPage({
    super.key
  });

  @override
  State<PastBookDetailsPage> createState() => PastBookDetailsState();
}

class PastBookDetailsState extends State<PastBookDetailsPage>{

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      body: Stack(
        children: [
          SafeArea(
            child: SingleChildScrollView(
              padding: const EdgeInsets.only(
                top: 70,
                left: 24,
                right: 24,
                bottom: 140,
              ),

              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  SizedBox(height: 20,),
                  BookThumbnail(
                    bookTitle: "One Dark Window", 
                    bookAuthor: "Rachel Gillig", 
                    bookCoverURL: 'assets/bookcover.png',
                    bookSize: "large",
                    onClick: () {
                      
                    },
                  ),
                  const SizedBox(height: 30),

                  const SizedBox(height: 30),

                  for (int i = 0; i < 10; i++) ...[
                    const SizedBox(height: 10),
                    MemberReadingCard(
                      avatarImage: "assets/pfp.png",
                      username: "Mehad",
                      badge: true,
                      stars: 2,
                    ),
                    const SizedBox(height: 10),
                    Divider(
                      color: Colors.black.withOpacity(0.05),
                    ),
                  ],

                ],
              ),
            ),
          ),
          // HEADER
          GoBackHeaderTab(
            pageName: "Rate Book",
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