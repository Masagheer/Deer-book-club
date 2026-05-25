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

          /// Fixed button above the SVG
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
                  },
                  child: CircleAvatar(
                    radius: 30,
                    backgroundColor: Color(0xFFE74265),
                    child: Center(
                      child: SvgPicture.asset('assets/svgs/Cross.svg',
                      width: 20,
                      )
                    )
                  ),
                )
                // child: const CircleAvatar(
                //   radius: 30,
                //   backgroundColor: Color(0xFFE74265),
                //   child: Icon(
                //     Icons.arrow_forward_ios,
                //     color: Colors.white,
                //     size: 20,
                //   ),
                // ),
              ),
            ),
          ),

          // GestureDetector(
          //   onTap: (){
          //     setState(() {
          //       selectedIndex = 0;
          //     });
          //   },

          //   child: Positioned(
          //     bottom: 65,
          //     left: 60,
          //     child: Center(
          //       child: SvgPicture.asset(
          //         selectedIndex == 0
          //         ? 'assets/svgs/Home.svg'
          //         : 'assets/svgs/Home-filled.svg'
          //         ,
          //       width: 20,
          //       height: 20,
          //       ),
          //     ) 
          //   ),
          // ),

          // GestureDetector(
          //   onTap: (){
          //     setState(() {
          //       selectedIndex = 1;
          //     });
          //   },

          //   child: Positioned(
          //     bottom: 65,
          //     right: 60,
          //     child: Center(
          //       child: 
          //       SvgPicture.asset(
          //         selectedIndex == 1
          //         ? 'assets/svgs/bookclub.svg'
          //         : 'assets/svgs/bookclub.svg',
          //         width: 20,
          //         height: 20,
          //       )
          //       ,
          //     ) 
          //   ),
          // ),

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
          // Home Icon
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

          // Positioned(
          //   bottom: 45,
          //   right: 40,
          //   child: GestureDetector(
          //     onTap: (){
          //       setState(() {
          //         selectedIndex = 1;
          //       });
          //     },
          //     child: Container(
          //       width: 60,
          //       height: 60,
          //       color: Colors.transparent,
          //       alignment: Alignment.center,
          //       child: SvgPicture.asset(
          //         selectedIndex == 1
          //         ? 'assets/svgs/bookclub-filled.svg'
          //         : 'assets/svgs/bookclub.svg'
          //         ,
          //       width: 20,
          //       height: 20,
          //       ),
          //     ) 
          //   )
          // ),

          // Positioned(
          //   bottom: 65,
          //   right: 60,
          //   child: Center(
          //     child: SvgPicture.asset('assets/svgs/bookclub.svg',
          //     width: 20,
          //     height: 20,
          //     ),
          //   ) 
          // ),


        ],
      ),
    );
  }
}