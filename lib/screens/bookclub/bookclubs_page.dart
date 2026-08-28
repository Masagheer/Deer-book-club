import 'package:flutter/material.dart';
import 'create_new_bookclub.dart';
import 'bookclub_details_page.dart';
import 'package:deer_bookclub_app/widgets/Fields/search_bar.dart';
import 'package:deer_bookclub_app/widgets/empty_state.dart';
import 'package:deer_bookclub_app/widgets/curved_navbar_controller.dart';
import 'package:deer_bookclub_app/widgets/headers/main_header_tab.dart';
import 'package:deer_bookclub_app/widgets/buttons/plus_button.dart';
import 'package:deer_bookclub_app/widgets/cards/bookclub_card.dart';
import 'package:deer_bookclub_app/controllers/library_edit_controller.dart';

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
                      books: [],
                      onSearch: (p0, p1) {
                        
                      },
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