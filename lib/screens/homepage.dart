import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:deer_bookclub_app/widgets/gradient_button.dart';
import 'package:deer_bookclub_app/widgets/secondary_button.dart';
import 'package:deer_bookclub_app/widgets/search_bar.dart';
import 'package:deer_bookclub_app/widgets/empty_state.dart';
import 'package:deer_bookclub_app/widgets/curved_navbar.dart';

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
          Positioned(
            top: 0,
            left: 0,
            right: 0,
            child: ClipRRect(
              child: BackdropFilter(
                filter: ImageFilter.blur(
                  sigmaX: 20,
                  sigmaY: 20,
                ),
                child: Container(
                  child: Padding(
                    padding: EdgeInsets.only(left: 30, right: 30, top: 40, bottom: 10,),
                    child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Container(
                            width: 40,
                            decoration: BoxDecoration(
                              boxShadow: [
                                BoxShadow(
                                  color: Color(0xfFE54368).withOpacity(0.1),
                                  blurRadius: 20,
                                  spreadRadius: 0,
                                  offset: const Offset(0, 4),
                                ),
                              ],
                            ),
                            child: SvgPicture.asset(
                              'assets/svgs/Bell.svg',
                              width: 24,
                            ),
                          ),
                          Text("Home",
                          style: GoogleFonts.figtree(
                            color: Colors.black,
                            fontSize: 17,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        Container(
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,

                            boxShadow: [
                              BoxShadow(
                                color: Colors.black.withOpacity(0.1),
                                blurRadius: 10.8,
                                spreadRadius: 0,
                                offset: const Offset(0, 4),
                              )
                            ]
                          ),
                          child: ClipRRect(
                            borderRadius: BorderRadiusGeometry.circular(999),
                            child: Image.asset('assets/pfp.png',
                              width: 43,
                              height: 43,
                              fit: BoxFit.cover,
                            ) 
                          )
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}