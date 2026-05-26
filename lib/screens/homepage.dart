import 'package:flutter/material.dart';
import 'package:deer_bookclub_app/widgets/gradient_button.dart';
import 'package:deer_bookclub_app/widgets/secondary_button.dart';
import 'package:deer_bookclub_app/widgets/search_bar.dart';
import 'package:deer_bookclub_app/widgets/empty_state.dart';
import 'package:deer_bookclub_app/widgets/curved_navbar.dart';
import 'package:deer_bookclub_app/widgets/main_header_tab.dart';

class HomePage extends StatefulWidget {
  const HomePage({super.key});

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage>{
  // HOME is active
  int selectedIndex = 0;
  bool isMenuOpen = false;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      resizeToAvoidBottomInset: false,
      backgroundColor: Colors.white,
      body: Stack(
        children: [
          // Main scrollable content
          SafeArea(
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
                  
                  HomepageEmptyState(),

                ],
              ),
            ),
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
        SizedBox(height: 74),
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