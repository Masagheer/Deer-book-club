import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:google_fonts/google_fonts.dart';

void main() {
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Flutter Demo',
      theme: ThemeData(
        colorScheme: .fromSeed(seedColor: const Color.fromARGB(100, 231, 66, 101)),
      ),
      home: OnBoardingPage(),
      debugShowCheckedModeBanner: false,
      // home: const MyHomePage(),
    );
  }
}

class OnBoardingPage extends StatelessWidget{
  const OnBoardingPage({super.key});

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
                    'assets/Onboarding_img1.png',
                    height: 330,
                  ),

                  SizedBox(height: 60),

                  Text(
                    "Read together,\nin real time",
                    textAlign: TextAlign.center,
                    style: GoogleFonts.breeSerif(
                      fontSize: 32,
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
                        height: 1.5,
                        color: Colors.grey[700],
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
            bottom: 0,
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
                  'assets/svgs/Navbar-bg.svg',
                  width: MediaQuery.of(context).size.width, // Match container width
                  height: 95,
                  fit: BoxFit.fill,
                  alignment: Alignment.center,
                ),
              ),
            ),
          ),

          /// Fixed button above the SVG
          Positioned(
            bottom: 65,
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
                child: const CircleAvatar(
                  radius: 30,
                  backgroundColor: Colors.pink,
                  child: Icon(
                    Icons.arrow_forward_ios,
                    color: Colors.white,
                    size: 20,
                  ),
                ),
              ),
            ),
          )
        ],
      ),
    );
  }
}

class MyHomePage extends StatefulWidget {
  const MyHomePage({super.key});

  @override
  State<MyHomePage> createState() => _MyHomePageState();
}

class _MyHomePageState extends State<MyHomePage> {
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Center(
        child: Column(
          mainAxisAlignment: .center,
          children: [
            const Text('You have pushed the button this many times:'),
          ],
        ),
      ),
    );
  }
}
