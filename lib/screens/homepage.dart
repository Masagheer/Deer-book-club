import 'package:deer_bookclub_app/screens/login_page.dart';
import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:google_fonts/google_fonts.dart';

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
      backgroundColor: Colors.white,
      body: Stack(
        children: [
          // Main scrollable content
          SafeArea(
            child: Padding(
              padding: EdgeInsets.symmetric(horizontal: 24),
              child: Column(
                children: [
                  SizedBox(height: 70),

                  Image.asset(
                    'assets/empty_states/No_books_empty_crop.png',
                    height: 330,
                  ),

                  SizedBox(height: 60),

                  Text(
                    "You don’t have any\n books yet",
                    textAlign: TextAlign.center,
                    style: GoogleFonts.breeSerif(
                      fontSize: 34,
                      height: 1.0,
                      color: Colors.black,
                    ),
                  ),

                  SizedBox(height: 18),

                  Padding(
                    padding: EdgeInsets.symmetric(horizontal: 40),
                    child: Text(
                      "See your friends' progress, \nreact to highlights and\n chat inside the book.",
                      textAlign: TextAlign.center,
                      style: GoogleFonts.figtree(
                        fontSize: 15,
                        height: 1.3,
                        color: Color(0xFFA2A2A2)
                      ),
                    ),
                  ),

                  Spacer(),

                  // Add bottom padding so content doesn't overlap with SVG
                  SizedBox(height: 120), 
                ],
              ),
            ),
          ),

          // Navbar SVG
          Positioned(
            bottom: -1, //negative number pushes it down more
            left: 0,
            right: 0,
            child: MediaQuery(
              data: MediaQuery.of(context).copyWith(textScaleFactor: 1.0),
              child: Container(
                // color: Colors.red,
                // width: MediaQuery.of(context).size.width + 0, // Explicit width
                width: double.infinity,
                // height: 100,
                child: SvgPicture.asset(
                  'assets/svgs/Curved-Navbar.svg',
                  width: MediaQuery.of(context).size.width, // Match container width
                  fit: BoxFit.fill,
                  alignment: Alignment.center,
                ),
              ),
            ),
          ),

          // FAB Menu Speed Dial
          /// MENU
          Positioned(
            bottom: 145,
            left: 0,
            right: 0,
            child: IgnorePointer(
              ignoring: !isMenuOpen,
              child: Center(
                child: AnimatedOpacity(
                  opacity: isMenuOpen ? 1 : 0, 
                  duration: Duration(milliseconds: 220),
                  child: AnimatedScale(
                    scale: isMenuOpen ? 1: 0.7, 
                    duration: Duration(milliseconds: 250),
                    curve: Curves.easeOutBack,
                    child: AnimatedSlide(
                      offset:isMenuOpen
                      ? Offset.zero
                      :  const Offset(0, 0.1),
                      duration: const Duration(milliseconds:  250),
                      curve: Curves.easeOut,
                      child: Column(
                        children: [
                          // Main Box
                          Container(
                            width: 220,
                            decoration: BoxDecoration(
                              color: Colors.white,
                              borderRadius: BorderRadius.circular(12),
                              boxShadow: [
                                BoxShadow(
                                  color: Colors.black12,
                                  blurRadius: 20,
                                  offset: Offset(0, 8),
                                )
                              ]
                            ),
                            child: Column(
                              children: [
                                _menuButton(
                                  title: "Upload Ebook",
                                  onTap: (){}
                                ),
                                Divider(height: 1, color: Color(0xFFE6E6E6),),

                                _menuButton(
                                  title: "Create Booclub",
                                  onTap: (){},
                                ),
                              ],
                            ),
                          ),
                          // pointer
                          Center(
                            child: Transform.translate(
                              offset: const Offset(0, -13),
                              child: Transform.rotate(
                                angle: 0.785398,
                                child: Container(
                                  width: 18,
                                  height: 18,
                                  decoration: const BoxDecoration(
                                    color: Colors.white,
                                  ),
                                ),
                              ),
                            ),
                          )
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),

          /// FAB
          Positioned(
            bottom: 84,
            left: 0,
            right: 0,
            child: Center(
              child: GestureDetector(
                onTap: () {
                  setState(() {
                    isMenuOpen = !isMenuOpen;
                  });
                },

                child: AnimatedRotation(
                  turns: isMenuOpen ? 0.125 : 0,
                  duration: Duration(milliseconds: 250),

                  child: CircleAvatar(
                    radius: 30,
                    backgroundColor: Color(0xFFE74265),
                    child: Icon(Icons.close, color: Colors.white),
                  ),
                ),
              ),
            ),
          ),


          // Plus Pink Button
          Positioned(
            bottom: 84,
            left: 0,
            right: 0,
            child: Center(
              child: Container(
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  boxShadow: [
                    BoxShadow(
                      color: const Color(0x40E54368), // 25% opacity
                      offset: const Offset(0, 4),     // X:0 Y:4
                      blurRadius: 4,                  // Blur:4
                      spreadRadius: 0,
                    ),
                  ],
                ),
                child: GestureDetector(
                  onTap: (){
                    setState(() {
                      isMenuOpen = !isMenuOpen;
                    });
                  },
                  child: AnimatedRotation(
                    turns: isMenuOpen ? 0.125 : 0, 
                    duration: Duration(milliseconds: 250),
                      child: CircleAvatar(
                        radius: 30,
                        backgroundColor: Color(0xFFE74265),
                        child: Center(
                          child: SvgPicture.asset('assets/svgs/Cross.svg',
                          width: 20,
                          )
                        )
                      ),
                    ),
                )
              ),
            ),
          ),

          // Home Icon
          Positioned(
            bottom: 25,
            left: 40,
            child: GestureDetector(
              onTap: (){
                setState(() {
                  selectedIndex = 0;
                });
              },
              child: Container(
                width: 60,
                height: 60,
                color: Colors.transparent,
                alignment: Alignment.center,
                
                child: Column(
                  children: [
                      SvgPicture.asset(
                          selectedIndex == 0
                          ? 'assets/svgs/Home-filled.svg'
                          : 'assets/svgs/Home.svg'
                          ,
                        width: 20,
                        height: 20,
                      ),
                      SizedBox(height: 15,),
                      Container(
                        width: 5,
                        height: 5,
                        alignment: Alignment.center,
                        decoration: BoxDecoration(
                          color: 
                          selectedIndex == 0
                          ?  Color.fromARGB(255, 255, 255, 255)
                          : Colors.transparent,
                          borderRadius: BorderRadius.circular(20),

                          border: Border.all(
                            color: 
                            selectedIndex == 0
                            ? Colors.white.withOpacity(0.4)
                            : Colors.transparent,
                            width: 1.5,
                          ),

                          boxShadow: [
                            BoxShadow(
                              color: 
                              selectedIndex == 0 
                              ? Color.fromARGB(255, 255, 255, 255).withOpacity(0.5)
                              : Colors.transparent,
                              blurRadius: 10,
                              spreadRadius: 6,
                            ),
                          ],
                        ),
                      ),
                    ],
                )
                
              ) 
            )
          ),
          // Bookclub Icon
          Positioned(
            bottom: 25,
            right: 40,
            child: GestureDetector(
              onTap: (){
                setState(() {
                  selectedIndex = 1;
                });
              },
              child: Container(
                width: 60,
                height: 60,
                color: Colors.transparent,
                alignment: Alignment.center,
                
                child: Column(
                  children: [
                      SvgPicture.asset(
                          selectedIndex == 1
                          ? 'assets/svgs/bookclub-filled.svg'
                          : 'assets/svgs/bookclub.svg'
                          ,
                        width: 20,
                        height: 20,
                      ),
                      SizedBox(height: 15,),
                      Container(
                        width: 5,
                        height: 5,
                        alignment: Alignment.center,
                        decoration: BoxDecoration(
                          color: 
                          selectedIndex == 1
                          ?  Color.fromARGB(255, 255, 255, 255)
                          : Colors.transparent,
                          borderRadius: BorderRadius.circular(20),

                          border: Border.all(
                            color: 
                            selectedIndex == 1
                            ? Colors.white.withOpacity(0.4)
                            : Colors.transparent,
                            width: 1.5,
                          ),

                          boxShadow: [
                            BoxShadow(
                              color: 
                              selectedIndex == 1
                              ? Color.fromARGB(255, 255, 255, 255).withOpacity(0.5)
                              : Colors.transparent,
                              blurRadius: 10,
                              spreadRadius: 6,
                            ),
                          ],
                        ),
                      ),
                    ],
                )
                
              ) 
            )
          )


        ],
      ),
    );
  }
}

Widget _menuButton({
  required String title,
  required VoidCallback onTap,
}) {
  return InkWell(
    borderRadius: BorderRadius.circular(20),
    onTap: onTap,
    child: Container(
      height: 42,
      alignment: Alignment.center,
      child: Text(
        title,
        style: GoogleFonts.figtree(
          fontSize: 14,
          // fontWeight: FontWeight.w500,
        ),
      ),
    ),
  );
}