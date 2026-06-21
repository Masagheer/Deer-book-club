import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:deer_bookclub_app/widgets/buttons/gradient_button.dart';
import 'package:deer_bookclub_app/widgets/buttons/secondary_button.dart';
import 'package:deer_bookclub_app/widgets/Fields/search_bar.dart';
import 'package:deer_bookclub_app/widgets/empty_state.dart';
import 'package:deer_bookclub_app/widgets/curved_navbar.dart';
import 'package:deer_bookclub_app/widgets/headers/main_header_tab.dart';
import 'package:deer_bookclub_app/widgets/cards/book_thumbnail.dart';
import 'package:deer_bookclub_app/widgets/cards/book_card.dart';

class HomePage extends StatefulWidget {
  const HomePage({super.key});

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage>{
  // HOME is active
  int selectedIndex = 0;
  bool isMenuOpen = false;
  final bookCount = 1;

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
                      placeholder: "Search your Library", 
                      filter: true
                    ),

                    bookCount <= 0 
                    ? HomepageEmptyState()
                    : HomepageBookx()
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
          MainHeaderTab(pageName: "Home",)
        ],
      ),
    );
  }
}

class HomepageEmptyState extends StatelessWidget{
  const HomepageEmptyState({
    super.key
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        SizedBox(height: 75),
        EmptyState(
          message: "You don’t have any\n books yet", 
          imageURL: 'assets/empty_states/No_books_empty_crop.png'
        ),
        SizedBox(height: 75),
        GradientButton(
          label: "Upload Ebook", 
          onPressed: () {},
        ),
        SizedBox(height: 9,),
        SecondaryButton(
          label: "Create Bookclub", 
          onPressed: (){} 
        ),
      ],
    );
  }
}

class HomepageBookx extends StatefulWidget{
  
  const HomepageBookx({
    super.key,
  });

  @override
  State<HomepageBookx> createState() => _HomepageBooksState();
}

class _HomepageBooksState extends State<HomepageBookx>{
  int showBookclub = 0;
  final ScrollController _bookclubController =  ScrollController();

  // temp books array
  final List<Map<String, String>> books = [
    {
      "title":"One Dark Window",
      "author":"Rachel Gillig",
      "cover":"assets/bookcover.png",
    },
    {
      "title":"You Like It Darker",
      "author":"Stephen King",
      "cover":"assets/bookcover2.png",
    },
    {
      "title":"Rat Queens",
      "author":"Kurtis J. Wiebe",
      "cover":"assets/bookcover3.png",
    },
    {
      "title":"House Of Hollow",
      "author":"Kurtis J. Wiebe",
      "cover":"assets/bookcover4.png",
    },
    {
      "title":"The Likeness",
      "author":"Tana French",
      "cover":"assets/bookcover5.png",
    },
  ];

  final List<Map<String, dynamic>> bookclubs = [
    {
      "bookclub_name":"Deer Bookclub",
      "books": 
      [
        {
          "title":"One Dark Window",
          "author":"Rachel Gillig",
          "cover":"assets/bookcover.png",
        },
        {
          "title":"House of Hollow",
          "author":"Stephen King",
          "cover":"assets/bookcover4.png",
        },
        {
          "title":"The Likeness",
          "author":"Tana French",
          "cover":"assets/bookcover5.png",
        },
      ]
    },
    {
      "bookclub_name":"Second bookclub",
      "books":
      [
        {
          "title":"One Dark Window",
          "author":"Rachel Gillig",
          "cover":"assets/bookcover.png",
        },
        {
          "title":"You Like It Darker",
          "author":"Stephen King",
          "cover":"assets/bookcover2.png",
        },
        {
          "title":"How to sell a haunted house",
          "author":"Grady Hendrix",
          "cover":"assets/bookcover6.png",
        },
      ] 
    },
    {
      "bookclub_name":"Three bookclub",
      "books":
      [
        {
          "title":"You Like It Darker",
          "author":"Stephen King",
          "cover":"assets/bookcover2.png",
        },
        {
          "title":"How to sell a haunted house",
          "author":"Grady Hendrix",
          "cover":"assets/bookcover6.png",
        },
      ] 
    }
  ];

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.start,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(height: 10,),
          Text("Currently reading",
            style: GoogleFonts.breeSerif(
              color: Colors.black,
              fontSize: 13,
            ) 
          ),
          SizedBox(height: 10,),
          // Our very first slider
          Transform.translate(
            offset: Offset(-24, 0),
            child: SizedBox(
              width: MediaQuery.of(context).size.width,
              height: 250,
              child: ListView.builder(
                scrollDirection: Axis.horizontal,
                clipBehavior: Clip.none,
                padding: EdgeInsets.only(right: 24), // ← add this
                itemCount: books.length,
                itemBuilder: (context, index) {
                  final book = books[index];
                  return Padding(
                    padding: EdgeInsetsGeometry.only(
                      left: index == 0 ? 24 : 14,
                    ),
                    child: BookThumbnail(
                      bookTitle: book["title"]!,
                      bookAuthor: book["author"]!,
                      bookCoverURL: book["cover"] as String,
                      progress: 0.6,
                      onClick: () {
                        
                      },
                    ),
                  );
                }
              ),
            ),
          ),

          // Bookclubs
          Transform.translate(
            offset: Offset(-24, 0),
            child: SizedBox(
              width: MediaQuery.of(context).size.width,
              height: 50,
              child: ListView.builder(
                scrollDirection: Axis.horizontal,
                clipBehavior: Clip.none,
                padding: EdgeInsets.only(right: 1),
                itemCount: bookclubs.length,
                controller: _bookclubController,
                itemBuilder: (context, index){

                  final bookclub = bookclubs[index];

                  return Padding(
                    padding: EdgeInsetsGeometry.only(
                      left: index == 0 ? 11 : 0,
                    ),
                    child: TextButton(
                      onPressed: () {
                        setState(() {
                          showBookclub = index;
                        });
                        _bookclubController.animateTo(
                          index * 120,
                          duration: Duration(milliseconds: 300),
                          curve: Curves.easeOut,
                        );
                      }, 
                      child: Text(bookclub["bookclub_name"],
                      style: GoogleFonts.breeSerif(
                        fontSize: 20,
                        color: Colors.black,
                      ),
                      ),
                    ),
                  );
                },
              ),
            ),
          ),
          
          // Bookclubs slider
          AnimatedSwitcher(
            duration: Duration(milliseconds: 350),
            transitionBuilder: (child, animation) {

              final slideAnimation = Tween<Offset>(
                begin: Offset(0.05, 0),
                end: Offset.zero,
              ).animate(animation);

              return FadeTransition(
                opacity: animation,
                child: SlideTransition(
                  position: slideAnimation,
                  child: child,
                ),
              );
            },
            child: Transform.translate(
              key: ValueKey(showBookclub),
              offset: Offset(-24, 0),
              child: SizedBox(
                width: MediaQuery.of(context).size.width,
                height: 270,
                child: ListView.builder(
                  scrollDirection: Axis.horizontal,
                  clipBehavior: Clip.none,
                  padding: EdgeInsets.only(right: 10),
                  itemCount: (bookclubs[showBookclub]["books"]as List).length,
                  itemBuilder: (context, index){

                    final clubBooks = bookclubs[showBookclub]["books"] as List;
                    final book = clubBooks[index];

                    return Padding(
                      padding: EdgeInsetsGeometry.only(
                        left: index == 0 ? 24 : 14,
                      ),
                      child: BookThumbnail(
                        bookTitle: book["title"]!, 
                        bookAuthor: book["author"]!, 
                        bookCoverURL: book["cover"] as String,
                        progress: 0.47,
                        onClick: () {
                          
                        },
                      ),
                    );
                  },
                ),
              ),
            ),
          ),
          
          Divider(
            color: Color(0xFFE6E6E6),
          ),
          SizedBox(height: 15,),
          BookCard(
            title: "One Dark Window",
            author: "Rachel Gillig",
            bookCover: 'assets/bookcover.png',
            progress: 0.36,
            clubImage: 'assets/bookclub-pfp.png',
          ),
          BookCard(
            title: "One Dark Window",
            author: "Rachel Gillig",
            bookCover: 'assets/bookcover.png',
            progress: 0.50,
          ),
          SizedBox(height: 160,),
        ],
      )
    );
  }
}