import 'package:deer_bookclub_app/widgets/buttons/gradient_button.dart';
import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:google_fonts/google_fonts.dart';
import 'create_new_bookclub.dart';
import 'package:deer_bookclub_app/widgets/Fields/search_bar.dart';
import 'package:deer_bookclub_app/widgets/empty_state.dart';
import 'package:deer_bookclub_app/widgets/curved_navbar.dart';
import 'package:deer_bookclub_app/widgets/headers/main_header_tab.dart';
import 'package:deer_bookclub_app/widgets/buttons/plus_button.dart';
import 'package:deer_bookclub_app/widgets/cards/bookclub_card.dart';
import 'package:deer_bookclub_app/widgets/headers/go_back_header_tab.dart';

class BookclubPage extends StatefulWidget {
  const BookclubPage({super.key});

  @override
  State<BookclubPage> createState() => _BookclubPageState();
}

class _BookclubPageState extends State<BookclubPage>{
  // HOME is active
  int selectedIndex = 1;
  bool isMenuOpen = false;
  int bookclubsCount = 10;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      resizeToAvoidBottomInset: false,
      backgroundColor: Colors.white,
      body: Stack(
        children: [
          // Main scrollable content
          SafeArea(
            child: SingleChildScrollView(
              child: Padding(
                padding: EdgeInsets.symmetric(horizontal: 24),
                child: Column(
                  children: [
                    SizedBox(height: 69,),

                    // Search bar
                    CustomSearchBar(
                      placeholder: "Search for Bookclubs", 
                      filter: false,
                    ),

                    bookclubsCount == 0 
                    ? BookclubpageEmptyState()
                    : BookclubsListing()
                    ,
                  ],
                ),
              ),
            )
          ),

          // Navbar start
          CurvedNavbar(
            selectedIndex: selectedIndex, 
            onChanged: (index) {
              setState(() {
                selectedIndex = index;
              });
            }
          ),

          // Header
          MainHeaderTab(pageName: "Bookclubs",)
        ],
      ),
    );
  }
}

class BookclubpageEmptyState extends StatelessWidget{
  const BookclubpageEmptyState({
    super.key
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        SizedBox(height: 75),
        EmptyState(
          message: "You don’t have any\n bookclubs yet", 
          imageURL: 'assets/empty_states/No_books_empty_crop.png'
        ),
        SizedBox(height: 75),
        PlusButton(
          label: "Create a new bookclub", 
          onTap: (){
            Navigator.push(
              context, MaterialPageRoute(
                builder: (context) => CreateNewBookclubPage()));
          } 
        ),
      ],
    );
  }
}

class BookclubsListing extends StatelessWidget{
  const BookclubsListing({super.key});

  @override
  Widget build(BuildContext context) {
    return Column(
        children: [
          SizedBox(height: 20,),
          BookclubCard(
            bookclubName: "Deer Bookclub",
            bookclubImage: 'assets/default_bookclub.png',
            currentBookx: 1,
            isCreator: true,
            onTap: () {
              Navigator.push(
                context, MaterialPageRoute(
                  builder: (context) => BookclubDetailsPage()
                )
              );
            },
          ),
          SizedBox(height: 10,),
          BookclubCard(
            bookclubName: "Deer Bookclub",
            bookclubImage: 'assets/default_bookclub.png',
            currentBookx: 10,
            isCreator: false,
            onTap: () {
              Navigator.push(
                context, MaterialPageRoute(
                  builder: (context) => BookclubDetailsPage()
                )
              );
            },
          ),
          SizedBox(height: 10,),
          BookclubCard(
            bookclubName: "Deet Bookclub",
            bookclubImage: 'assets/default_bookclub.png',
            isCreator: false,
            onTap: () {
              Navigator.push(
                context, MaterialPageRoute(
                  builder: (context) => BookclubDetailsPage()
                )
              );
            },
          ),
          SizedBox(height: 10,),
          PlusButton(
            label: "Create a new bookclub", 
            onTap: (){
            Navigator.push(
              context, MaterialPageRoute(
                builder: (context) => CreateNewBookclubPage()));
            }
          ),
        ],
      );
  }
}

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

                      _statItem("2", "Completed"),

                      _statItem("14", "Members"),

                      _statItem("1 Oct", "Created"),
                    ],
                  ),

                  const SizedBox(height: 15),

                  Divider(
                    color: Colors.black.withOpacity(0.1),
                  ),

                  const SizedBox(height: 15),

                  // CURRENT BOOK HEADER
                  _sectionHeader(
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
                  _sectionHeader(
                    title: "Announcements",
                    action: "View All",
                    onTap: () {
                      
                    },
                  ),

                  const SizedBox(height: 18),

                  _announcementCard(
                    title: "Meeting this Friday at 7pm",
                    message: "Read until Chapter 6 by next week. Discussion on Whatsapp",
                    date: "21/2/2025",
                    time: "07: 00 PM",
                  ),

                  const SizedBox(height: 0),

                  _announcementCard(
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
                  _sectionHeader(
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
                  _sectionHeader(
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

                      _pastBook(
                        image: "assets/bookcover4.png",
                        title: "House Of Hollow",
                        author: "Rachel Gillig",
                      ),

                      SizedBox(width: 7,),

                      _pastBook(
                        image: "assets/bookcover3.png",
                        title: "Rat Queens",
                        author: "Tana French",
                      ),

                      SizedBox(width: 7,),

                      _pastBook(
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
            onIconPressed: () {},
          ),
        ],
      ),
    );
  }
}

Widget _statItem(String number, String label) {
  return Column(
    children: [
      Text(
        number,
        style: GoogleFonts.breeSerif(
          fontSize: 17,
        ),
      ),

      const SizedBox(height: 0),

      Text(
        label,
        style: GoogleFonts.figtree(
          fontSize: 13,
          color: Color(0xFFA2A2A2),
        ),
      ),
    ],
  );
}

Widget _sectionHeader({
  required String title,
  required String action,
  required VoidCallback onTap,
}) {
  return Row(
    mainAxisAlignment: MainAxisAlignment.spaceBetween,
    children: [

      Text(
        title,
        style: GoogleFonts.figtree(
          fontSize: 13,
        ),
      ),

      GestureDetector(
        onTap: onTap,
        child: Row(
          children: [

            Text(
              action,
              style: GoogleFonts.figtree(
                fontSize: 14,
                color: Color(0xFFE74265),
              ),
            ),

            const SizedBox(width: 6),

            Icon(
              Icons.arrow_forward_ios_rounded,
              size: 13,
              color: Color(0xFFE74265),
            ),
          ],
        ),
      ),
    ],
  );
}

Widget _announcementCard({
  required String title,
  required String message,
  required String date,
  required String time,
}) {
  return Container(
    margin: const EdgeInsets.only(bottom: 10),
    padding: const EdgeInsets.all(14),

    decoration: BoxDecoration(
      color: Colors.white,

      borderRadius: BorderRadius.circular(12),

      border: Border.all(
        color: Colors.black.withOpacity(0.1),
      ),
    ),

    child: IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [

          // Pink accent bar
          Container(
            width: 5,
            // height: 60,

            decoration: BoxDecoration(
              color: const Color(0xFFF5B7C4),
              borderRadius: BorderRadius.circular(20),
            ),
          ),

          const SizedBox(width: 12),

          // Text
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [

                Text(
                  title,
                  style: GoogleFonts.breeSerif(
                    fontSize: 14,
                    color: Colors.black,
                  ),
                ),

                const SizedBox(height: 4),

                Text(
                  message,
                  style: GoogleFonts.figtree(
                    fontSize: 12,
                    color: const Color(0xFFA2A2A2),
                  ),
                ),
              ],
            ),
          ),

          const SizedBox(width: 12),

          // Date
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [

              Text(
                date,
                style: GoogleFonts.figtree(
                  fontSize: 11,
                  color: const Color(0xFFA2A2A2),
                ),
              ),

              const SizedBox(height: 4),

              Text(
                time,
                style: GoogleFonts.figtree(
                  fontSize: 11,
                  color: const Color(0xFFA2A2A2),
                ),
              ),
            ],
          ),
        ],
      ),
    ),
  );
}

class PollCard extends StatefulWidget {
  const PollCard({super.key});

  @override
  State<PollCard> createState() => _PollCardState();
}

class _PollCardState extends State<PollCard> {
  bool selected = false;
  double progress = 0.15;

  void vote() {
    setState(() {
      selected = !selected;

      progress = selected ? 0.75 : 0.15;
    });
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: vote,

      child: AnimatedContainer(
        duration: const Duration(milliseconds: 280),
        curve: Curves.easeOut,

        margin: const EdgeInsets.only(bottom: 14),
        padding: const EdgeInsets.all(12),

        decoration: BoxDecoration(
          color: Colors.white,

          borderRadius: BorderRadius.circular(12),

          border: Border.all(
            color: selected
                ? const Color(0xFFE74265).withOpacity(0.3)
                : Colors.black.withOpacity(0.06),
          ),

          boxShadow: selected
              ? [
                  BoxShadow(
                    color: const Color(0xFFE74265)
                        .withOpacity(0.08),
                    blurRadius: 18,
                    spreadRadius: 1,
                  ),
                ]
              : [],
        ),

        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [

            // COVER
            ClipRRect(
              borderRadius: BorderRadius.circular(8),
              child: Image.asset(
                'assets/bookcover.png',
                width: 58,
                height: 88,
                fit: BoxFit.cover,
              ),
            ),

            const SizedBox(width: 12),

            // INFO
            Expanded(
              child: Column(
                crossAxisAlignment:
                    CrossAxisAlignment.start,
                children: [

                  // TITLE + RADIO
                  Row(
                    mainAxisAlignment:
                        MainAxisAlignment.spaceBetween,

                    crossAxisAlignment:
                        CrossAxisAlignment.start,

                    children: [

                      Expanded(
                        child: Text(
                          "One Dark Window",
                          style: GoogleFonts.breeSerif(
                            fontSize: 14,
                            color: Colors.black,
                          ),
                        ),
                      ),

                      AnimatedContainer(
                        duration:
                            const Duration(milliseconds: 220),

                        curve: Curves.easeOut,

                        width: 24,
                        height: 24,

                        decoration: BoxDecoration(
                          shape: BoxShape.circle,

                          border: Border.all(
                            color:
                                const Color(0xFFE74265),
                            width: 1.5,
                          ),

                          color: selected
                              ? const Color(0xFFE74265)
                              : Colors.transparent,
                        ),

                        child: AnimatedScale(
                          duration:
                              const Duration(milliseconds: 200),

                          scale: selected ? 1 : 0,

                          child: const Icon(
                            Icons.check,
                            size: 14,
                            color: Colors.white,
                          ),
                        ),
                      ),
                    ],
                  ),

                  const SizedBox(height: 6),

                  // DESCRIPTION
                  RichText(
                    text: TextSpan(
                      style: GoogleFonts.figtree(
                        fontSize: 12,
                        color: const Color(0xFF4B4B4B),
                        height: 1.4,
                      ),

                      children: [

                        const TextSpan(
                          text:
                              "Elspeth needs a monster. The monster needs her. Elspeth Spindle needs more than luck to stay safe. ",
                        ),

                        WidgetSpan(
                          alignment:
                              PlaceholderAlignment.middle,

                          child: GestureDetector(
                            onTap: () {

                              Navigator.push(
                                context,
                                MaterialPageRoute(
                                  builder: (context) =>
                                      const BookclubDetailsPage(),
                                ),
                              );
                            },

                            child: Text(
                              "more",
                              style: GoogleFonts.figtree(
                                color:
                                    const Color(0xFFE74265),

                                fontWeight:
                                    FontWeight.w600,
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),

                  const SizedBox(height: 12),

                  // PROGRESS
                  TweenAnimationBuilder<double>(
                    tween: Tween(
                      begin: 0,
                      end: progress,
                    ),

                    duration:
                        const Duration(milliseconds: 450),

                    curve: Curves.easeOutCubic,

                    builder: (
                      context,
                      value,
                      child,
                    ) {
                      return ClipRRect(
                        borderRadius:
                            BorderRadius.circular(999),

                        child: LinearProgressIndicator(
                          value: value,
                          minHeight: 6,

                          backgroundColor:
                              const Color(0xFFF1F1F1),

                          valueColor:
                              const AlwaysStoppedAnimation(
                            Color(0xFFE74265),
                          ),
                        ),
                      );
                    },
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

Widget _pastBook({
  required String image,
  required String title,
  required String author,
  double rating = 0,
}) {
  return SizedBox(
    width: 100,

    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [

        // Cover
        Stack(
          children: [

            ClipRRect(
              borderRadius: BorderRadius.circular(10),

              child: Image.asset(
                image,
                width: 100,
                height: 155,
                fit: BoxFit.cover,
              ),
            ),

            // Rating badge
            if (rating > 0)
              Positioned(
                top: 8,
                right: 8,

                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 4,
                  ),

                  decoration: BoxDecoration(
                    color: Colors.black.withOpacity(0.7),
                    borderRadius: BorderRadius.circular(999),
                  ),

                  child: Row(
                    children: [

                      const Icon(
                        Icons.star_rounded,
                        size: 12,
                        color: Color(0xFFFFD54F),
                      ),

                      const SizedBox(width: 2),

                      Text(
                        rating.toString(),
                        style: GoogleFonts.figtree(
                          fontSize: 11,
                          fontWeight: FontWeight.w600,
                          color: Colors.white,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
          ],
        ),

        const SizedBox(height: 5),

        // Title
        Text(
          title,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,

          style: GoogleFonts.breeSerif(
            fontSize: 11,
            color: Colors.black,
          ),
        ),

        const SizedBox(height: 2),

        // Author
        Text(
          author,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,

          style: GoogleFonts.figtree(
            fontSize: 9,
            color: const Color(0xFFA2A2A2),
          ),
        ),
      ],
    ),
  );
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

class BookclubRulesPopup extends StatelessWidget {
  const BookclubRulesPopup({super.key});

  @override
  Widget build(BuildContext context) {
    final screenWidth = MediaQuery.of(context).size.width;
    final headerHeight = screenWidth * (66/402);

    final List<String> rules = [
      "Be respectful",
      "Spoilers must be hidden",
      "Spoilers must be hidden",
      "No Bullying",
    ];

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [

        // FIXED HEADER AREA
        SizedBox(
          height: headerHeight,
          child: Stack(
            clipBehavior: Clip.none,
            children: [

              Positioned.fill(
                child: Image.asset(
                  'assets/popup-curved-top.png',
                  fit: BoxFit.fill,
                ),
              ),

              // Profile Image
              Positioned(
                top: 5,
                left: 0,
                right: 0,
                child: Center(
                  child: Container(
                    width: 60,
                    height: 60,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      border: Border.all(color: Colors.white, width: 3),
                    ),
                    child: ClipOval(
                      child: Image.asset(
                        'assets/default_bookclub.png',
                        fit: BoxFit.cover,
                      ),
                    ),
                  ),
                ),
              ),

              Positioned(
                top: 52,
                right: 22,
                child: GestureDetector(
                  onTap: () => Navigator.pop(context),
                  child: Container(
                    width: 38,
                    height: 38,
                    decoration: const BoxDecoration(
                      color: Color(0xFFF2F2F2),
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(
                      Icons.close,
                      size: 18,
                      color: Color(0xFFA2A2A2),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),

        // DYNAMIC BODY
        Container(
          width: double.infinity,
          color: Colors.white,

          child: Padding(
            padding: const EdgeInsets.fromLTRB(
              28,
              10,
              28,
              40,
            ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [

                  Text(
                    "Bookclub Rules",
                    style: GoogleFonts.breeSerif(
                      fontSize: 22,
                      color: Colors.black,
                    ),
                  ),

                  const SizedBox(height: 34),

                  ListView.separated(
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    itemCount: rules.length,
                    separatorBuilder: (_, __) => const SizedBox(height: 18),
                    itemBuilder: (context, index) {
                      return Text(
                        "${index + 1}. ${rules[index]}",
                        textAlign: TextAlign.center,
                        style: GoogleFonts.figtree(
                          fontSize: 14,
                          color: const Color(0xFFA2A2A2),
                          height: 1.4,
                        ),
                      );
                    },
                  ),

                  const SizedBox(height: 40),

                  GradientButton(
                    label: "Done",
                    onPressed: () => Navigator.pop(context),
                  ),
                ],
              ),
            ),
          ),
        ],
    );
  }
}

// void showBookclubRulesPopup(BuildContext context) {
//   showModalBottomSheet(
//     context: context,
//     isScrollControlled: true,
//     backgroundColor: Colors.transparent,

//     builder: (context) {
//       return Stack(
//         clipBehavior: Clip.none,
//         children: [

//           // MAIN POPUP
//           Container(
//             height: 430,

//             margin: const EdgeInsets.only(top: 50),

//             decoration: const BoxDecoration(
//               image: DecorationImage(
//                 image: AssetImage(
//                   'assets/Bookcub-rules-popup.png',
//                 ),
//                 fit: BoxFit.cover,
//               ),
//             ),

//             child: Padding(
//               padding: const EdgeInsets.symmetric(
//                 horizontal: 28,
//               ),

//               child: Column(
//                 children: [

//                   const SizedBox(height: 100),

//                   // TITLE
//                   Text(
//                     "Bookclub Rules",
//                     style: GoogleFonts.breeSerif(
//                       fontSize: 22,
//                       color: Colors.black,
//                     ),
//                   ),

//                   const SizedBox(height: 45),

//                   // RULES
//                   Text(
//                     "1. Be Respectful",
//                     textAlign: TextAlign.center,

//                     style: GoogleFonts.figtree(
//                       fontSize: 16,
//                       // fontWeight: FontWeight.w700,
//                       color: const Color(0xFFA2A2A2),
//                     ),
//                   ),

//                   const SizedBox(height: 16),

//                   Text(
//                     "2. Spoilers must be hidden.\nThey will not be tolerated.",
//                     textAlign: TextAlign.center,

//                     style: GoogleFonts.figtree(
//                       fontSize: 16,
//                       // fontWeight: FontWeight.w700,
//                       color: const Color(0xFFA2A2A2),
//                     ),
//                   ),

//                   const Spacer(),

//                   // DONE BUTTON
//                   GradientButton(
//                     label: "Done", 
//                     onPressed: (){
//                       Navigator.pop(context);
//                     }
//                   ),

//                   const SizedBox(height: 35),
//                 ],
//               ),
//             ),
//           ),

//           // FLOATING PROFILE IMAGE
//           Positioned(
//             top: 63,
//             left: 0,
//             right: 0,

//             child: Center(
//               child: Container(
//                 width: 63,
//                 height: 63,

//                 decoration: BoxDecoration(
//                   shape: BoxShape.circle,
//                   color: Colors.white,
//                 ),

//                 child: Padding(
//                   padding: const EdgeInsets.all(0),

//                   child: ClipOval(
//                     child: Image.asset(
//                       'assets/default_bookclub.png',
//                       fit: BoxFit.cover,
//                     ),
//                   ),
//                 ),
//               ),
//             ),
//           ),

//           // CLOSE BUTTON
//           Positioned(
//             top: 100,
//             right: 15,

//             child: GestureDetector(
//               onTap: () {
//                 Navigator.pop(context);
//               },

//               child: Container(
//                 width: 34,
//                 height: 34,

//                 decoration: BoxDecoration(
//                   shape: BoxShape.circle,
//                   color: const Color(0xFFF1F1F1),
//                 ),

//                 child: const Icon(
//                   Icons.close,
//                   color: Color(0xFFA2A2A2),
//                 ),
//               ),
//             ),
//           ),
//         ],
//       );
//     },
//   );
// }