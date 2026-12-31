import 'package:deer_bookclub_app/widgets/theme/app_colors.dart';
import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:deer_bookclub_app/screens/homepage.dart';
import 'package:deer_bookclub_app/screens/bookclub/bookclubs_page.dart';

class CurvedNavbar extends StatefulWidget{
  final int selectedIndex;
  final Function(int) onChanged;
  final VoidCallback onUploadBook;
  // final Function(String) uploadEpubBook;

  const CurvedNavbar({
    super.key,
    required this.selectedIndex,
    required this.onChanged,
    required this.onUploadBook,
  }) ;

  @override
  State<CurvedNavbar> createState() => _CustomNavbarState();
}

class _CustomNavbarState extends State<CurvedNavbar>{
  bool isMenuOpen = false;

  @override
  Widget build(BuildContext context) {
    return Stack(
      children: [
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
                                  onTap: widget.onUploadBook,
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
                    backgroundColor: context.colors.brand,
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
                      color: context.colors.tone(const Color(0x40E54368)), // 25% opacity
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
                        backgroundColor: context.colors.brand,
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
                // Prevent reopening same page
                if (widget.selectedIndex != 0) {
                  Navigator.pushReplacement(
                    context,
                    PageRouteBuilder(
                      pageBuilder: (context, animation, secondaryAnimation) =>
                          HomePage(),

                      transitionDuration: Duration.zero,
                      reverseTransitionDuration: Duration.zero,
                    ),
                  );
                }
                widget.onChanged(0);
                // setState(() {
                //   widget.selectedIndex = 0;
                // });
              },
              child: Container(
                width: 60,
                height: 60,
                color: Colors.transparent,
                alignment: Alignment.center,
                
                child: Column(
                  children: [
                      SvgPicture.asset(
                        widget.selectedIndex == 0
                          // selectedIndex == 0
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
                          widget.selectedIndex == 0
                          // selectedIndex == 0
                          ?  Color.fromARGB(255, 255, 255, 255)
                          : Colors.transparent,
                          borderRadius: BorderRadius.circular(20),

                          border: Border.all(
                            color: 
                            widget.selectedIndex == 0
                            // selectedIndex == 0
                            ? Colors.white.withOpacity(0.4)
                            : Colors.transparent,
                            width: 1.5,
                          ),

                          boxShadow: [
                            BoxShadow(
                              color: 
                              widget.selectedIndex == 0
                              // selectedIndex == 0 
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
                if (widget.selectedIndex != 1) {
                  Navigator.pushReplacement(
                    context,
                    PageRouteBuilder(
                      pageBuilder: (context, animation, secondaryAnimation) =>
                          BookclubPage(),

                      transitionDuration: Duration.zero,
                      reverseTransitionDuration: Duration.zero,
                    ),
                  );
                }
                widget.onChanged(1);
                // setState(() {
                //   selectedIndex = 1;
                // });
              },
              child: Container(
                width: 60,
                height: 60,
                color: Colors.transparent,
                alignment: Alignment.center,
                
                child: Column(
                  children: [
                      SvgPicture.asset(
                        widget.selectedIndex == 1
                          // selectedIndex == 1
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
                          widget.selectedIndex == 1
                          // selectedIndex == 1
                          ?  Color.fromARGB(255, 255, 255, 255)
                          : Colors.transparent,
                          borderRadius: BorderRadius.circular(20),

                          border: Border.all(
                            color: 
                            widget.selectedIndex == 1
                            // selectedIndex == 1
                            ? Colors.white.withOpacity(0.4)
                            : Colors.transparent,
                            width: 1.5,
                          ),

                          boxShadow: [
                            BoxShadow(
                              color: 
                              widget.selectedIndex == 1
                              // selectedIndex == 1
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
          // navbar end
      ],
    );
  }
}

// FAB speed dial Menubuttons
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