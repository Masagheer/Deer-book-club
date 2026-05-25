import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:pin_code_fields/pin_code_fields.dart';
import 'package:flutter/services.dart';

void main() {
  // enable immersive mode - app takes full screen so no android navbar etc.
  WidgetsFlutterBinding.ensureInitialized();

  SystemChrome.setEnabledSystemUIMode(
    SystemUiMode.immersiveSticky,
  );

  // SystemChrome.setSystemUIOverlayStyle(
  //   const SystemUiOverlayStyle(
  //     statusBarColor: Colors.transparent,
  //     systemNavigationBarColor: Colors.transparent,
  //   ),
  // );

  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Flutter Demo',
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(
          seedColor: const Color(0xFFE74265),
        ),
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
                child: GestureDetector(
                  onTap: (){
                    Navigator.push(
                      context, 
                      MaterialPageRoute(
                        builder: (context) => const LoginPage(),
                      ),
                    );
                  },
                  child: const CircleAvatar(
                    radius: 30,
                    backgroundColor: Color(0xFFE74265),
                    child: Icon(
                      Icons.arrow_forward_ios,
                      color: Colors.white,
                      size: 20,
                    ),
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
          )
        ],
      ),
    );
  }
}

class LoginPage extends StatefulWidget {
  const LoginPage({super.key});

  @override
  State<LoginPage> createState() => _LoginPageState();
}

class _LoginPageState extends State<LoginPage> {
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      body: SafeArea(
        child: Padding(padding: EdgeInsets.symmetric(horizontal: 20),
          child: Column(
            mainAxisAlignment: .center,
            crossAxisAlignment: .start,
            children: [
              SizedBox(height: 30,),

              // heading
              Text("Welcome,",
              style: GoogleFonts.breeSerif(
                color: Colors.black,
                fontSize: 28
              ),
              ),

              Text("Sign in to continue",
              style: GoogleFonts.figtree(
                color: Color(0xFFA2A2A2),
                fontSize: 17,
                fontWeight: FontWeight.bold,
                ),
              ),

              SizedBox(height: 90,),

              // forms

              TextFormField(
                style: GoogleFonts.breeSerif(
                  fontSize: 15,
                  color: Colors.black,
                ),

                decoration: InputDecoration(
                  labelText: "Email",

                  labelStyle: GoogleFonts.figtree(
                    fontSize: 14,
                    color: const Color(0xFFA2A2A2),
                  ),

                  enabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(10),
                    borderSide: const BorderSide(
                      color: Color(0xFFE6E6E6),
                      width: 1.2,
                    ),
                  ),

                  focusedBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(10),
                    borderSide: const BorderSide(
                      color: Color(0xFFF16E88),
                      width: 1.2,
                    ),
                  ),

                  contentPadding: const EdgeInsets.symmetric(
                    horizontal: 22,
                    vertical: 13,
                  ),
                ),
              ),

              // TextFormField(
              //   decoration: InputDecoration(
              //     labelText:  "Email",
              //     labelStyle: GoogleFonts.breeSerif(
              //       fontSize: 16,
              //       color: Color(0xFFA2A2A2)
              //     ),
              //     border: OutlineInputBorder(
              //       borderRadius: BorderRadius.circular(14),
              //     )
              //   ),
              // ),

              SizedBox(height:12,),

              TextFormField(
                style: GoogleFonts.breeSerif(
                  fontSize: 15,
                  color: Colors.black,
                ),

                decoration: InputDecoration(
                  labelText: "Password",
                  labelStyle: GoogleFonts.figtree(
                    fontSize: 14,
                    color: Color(0xFFA2A2A2),
                  ),

                  enabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(10),
                    borderSide: BorderSide(
                      color: Color(0xFFE6E6E6),
                      width: 1.0,
                    )
                  ),

                  focusedBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(10),
                    borderSide: BorderSide(
                      color: Color(0xFFF16E88),
                      width: 1.0,
                    )
                  ),

                  contentPadding: EdgeInsets.symmetric(
                    horizontal: 22,
                    vertical: 13,
                  )
                ),
              ),

              Align(
                alignment: Alignment.centerRight,
                child: TextButton(onPressed: () {
                  Navigator.push(
                    context, 
                    MaterialPageRoute(
                      builder: (context) => const ForgetPassword(),
                    ),
                  );
                }, 
                  child: Text("Forgot Password?",
                    style: GoogleFonts.figtree(
                      color: Colors.black,
                      fontSize: 14,
                      ),
                  ),
                ),
              ),

              SizedBox(height: 70,),

              GradientButton(label: "Login", onPressed: (){
                Navigator.push(context,
                MaterialPageRoute(builder: (context) => const HomePage()));
              }),

              // SizedBox(
              //   width: double.infinity,
              //   height: 50,
              //   child: DecoratedBox(
              //     decoration: BoxDecoration(
              //       borderRadius: BorderRadius.circular(10),
              //       gradient: LinearGradient(
              //         colors: [
              //           Color(0xFFEC3E60),
              //           Color(0xFFEC3E60),
              //           Color(0xFFFDD1D1),
              //         ],
              //       ),
              //     ),
              //     child: ElevatedButton(
              //       onPressed: () {}, 
              //       style: ElevatedButton.styleFrom(
              //         backgroundColor: Colors.transparent,
              //         shadowColor: Colors.transparent,
              //       ),
              //       child: Text("Login",
              //         style: GoogleFonts.figtree(
              //           fontSize: 15,
              //           color: Colors.white,
              //           fontWeight: FontWeight.w600,
              //         ),
              //       ),
              //     ), 
              //   ), 
              // ),

              SizedBox(height: 10,),
              
              ConnectWithGoogle(onPressed: (){
                Navigator.push(context, 
                  MaterialPageRoute(builder: (context) => const HomePage())
                );
              }),

              // SizedBox(
              //   width: double.infinity,
              //   height: 50,
              //   child: DecoratedBox(
              //     decoration: BoxDecoration(
              //       borderRadius: BorderRadius.circular(10),
              //       gradient: LinearGradient(
              //         colors: [
              //           Color(0xFFECF0F3),
              //           Color(0xFFECF0F3),
              //         ],
              //       ),
              //     ),
              //     child: ElevatedButton(
              //       onPressed: () {}, 
              //       style: ElevatedButton.styleFrom(
              //         backgroundColor: Colors.transparent,
              //         shadowColor: Colors.transparent,
              //       ),
              //       child: Row (
              //         mainAxisAlignment: MainAxisAlignment.center,
              //         children: [
              //           Image.asset('assets/google-icon.png',
              //           width: 20,
              //           height: 20,
              //           ),
              //           SizedBox(width: 10,),
              //           Text("Connect with Google",
              //             style: GoogleFonts.figtree(
              //               fontSize: 15,
              //               color: Color(0xFFEC3E60),
              //               fontWeight: FontWeight.w600,
              //             ),
              //           ),
              //         ],
              //       ),
              //     ), 
              //   ), 
              // ),

              // ElevatedButton(onPressed: () {}, 
              //   child: Text("Connect with Google"),
              // ),

              // Spacer(),

              SizedBox(height: 90,),

              Align(
                alignment: AlignmentGeometry.center,
                child: 
                  TextButton(
                    onPressed: () {
                      Navigator.push(
                        context, 
                        MaterialPageRoute(
                          builder: (context) => const SignUpPage()),
                      );
                    }, 
                    child: RichText(
                      text: TextSpan(
                        children: [
                          TextSpan(
                            text: "I'm a new user, ",
                            style: GoogleFonts.figtree(
                              color: Colors.black,
                              fontSize: 14,
                              fontWeight: FontWeight.w500,
                            )
                          ),
                          TextSpan(
                            text: "Sign Up",
                            style: GoogleFonts.figtree(
                              color: Color(0xFFEC3E60),
                              fontSize: 14,
                              fontWeight: FontWeight.w500,
                            )
                          ),
                        ],
                      )
                    ),
                    // child: Text("I'm a new user. Sign UP",
                    //   style: GoogleFonts.figtree(
                    //     color: Color(0xFFEC3E60),
                    //     fontSize: 14,
                    //     fontWeight: FontWeight.w500,
                    //   )
                    // )
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// Sign Up Page
class SignUpPage extends StatefulWidget {
  const SignUpPage({super.key});

  @override
  State<SignUpPage> createState() => _SignPageState();
}

class _SignPageState extends State<SignUpPage> {
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      body: SafeArea(
        child: Padding(padding: EdgeInsets.symmetric(horizontal: 20),
          child: Column(
            mainAxisAlignment: .center,
            crossAxisAlignment: .start,
            children: [
              SizedBox(height: 30,),

              // Heading & Subtitle
              HeadingAndSubtitle(
                heading: "Create a new account,",
                subtitle: "Sign up and Get Started",
              ),
              SizedBox(height: 50,),

              // Nickname
              CustomInputField(label: "Nickname"),
              SizedBox(height:12,),

              // Email
              CustomInputField(label: "Email"),
              SizedBox(height:12,),

              // Gender
              CustomInputField(label: "Gender"),
              SizedBox(height:12,),

              // Password
              CustomInputField(label: "Password"),
              SizedBox(height: 50,),

              // CTA Button
              GradientButton(
                label: "Register",
                onPressed: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(builder: (context) => const HomePage()),
                  );
                },
              ),
              SizedBox(height: 10,),
              ConnectWithGoogle(onPressed: () {
                Navigator.push(context, MaterialPageRoute(builder: (context) => const HomePage()));
              },),

              SizedBox(height: 90,),

              // Go to Login
              Align(
                alignment: AlignmentGeometry.center,
                child: 
                  TextButton(
                    onPressed: () {
                      Navigator.push(
                        context, 
                        MaterialPageRoute(
                          builder: (context) => const LoginPage(),
                        ),
                      );
                    }, 
                    child: RichText(
                      text: TextSpan(
                        children: [
                          TextSpan(
                            text: "I already have an account, ",
                            style: GoogleFonts.figtree(
                              color: Colors.black,
                              fontSize: 14,
                              fontWeight: FontWeight.w500,
                            )
                          ),
                          TextSpan(
                            text: "Sign In",
                            style: GoogleFonts.figtree(
                              color: Color(0xFFEC3E60),
                              fontSize: 14,
                              fontWeight: FontWeight.w500,
                            )
                          ),
                        ],
                      )
                    ),
                ),
              ),

            ],
          ),
        ),
      ),
    );
  }
}

// Forget Password Page
class ForgetPassword extends StatefulWidget {
  const ForgetPassword({super.key});

  @override
  State<ForgetPassword> createState() => _ForgetPasswordState();
}

class _ForgetPasswordState extends State<ForgetPassword> {
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      body: SafeArea(
        child: Padding(padding: EdgeInsets.symmetric(horizontal: 20),
          child: Column(
            mainAxisAlignment: .start,
            crossAxisAlignment: .start,
            children: [
              Align(
                alignment: Alignment.center,
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.start,
                  children: [
                    Image.asset('assets/Arrow_back.png',
                    width: 7,
                    height: 12,
                    ),
                    SizedBox(width: 1),
                    TextButton(onPressed: () {
                      Navigator.push(
                        context, 
                        MaterialPageRoute(
                          builder: (context) => const LoginPage(),
                        ),
                      );
                    }, 
                    child: Text("Go Back",
                      style: GoogleFonts.figtree(
                        fontSize: 15,
                        color: Colors.black,
                      ),
                    )
                    )
                  ],
                ),
              ),
              SizedBox(height: 25,),

              // Heading & Subtitle
              HeadingAndSubtitle(
                heading: "Enter your Email",
                subtitle: "Enter the email linked to your account",
              ),
              SizedBox(height: 180,),

              // Email
              CustomInputField(label: "Email"),
              SizedBox(height: 10,),

              // CTA Button
              GradientButton(
                  label: "Enter",
                  onPressed: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(builder: (context) => const VerifyEmailPage()),
                    );
                  },
                )
              ],
            ),
        ),
      ),
    );
  }
}

// Verify email
class VerifyEmailPage extends StatefulWidget {
  const VerifyEmailPage({super.key});

  @override
  State<VerifyEmailPage> createState() => _VerifyEmailPage();
}

class _VerifyEmailPage extends State<VerifyEmailPage> {
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      body: SafeArea(
        child: Padding(padding: EdgeInsets.symmetric(horizontal: 20),
          child: Column(
            mainAxisAlignment: .start,
            crossAxisAlignment: .start,
            children: [
              SizedBox(height: 13,),
              GoBackButton(
                label: "Go Back",
                onPressed: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(builder: (context) => const ForgetPassword()),
                  );
                },
              ),
              SizedBox(height: 25,),
              
              // Heading & Subtitle
              HeadingAndSubtitle(
                heading: "Verify your Email",
                subtitle: "We sent a 4-digit code to your email.",
              ),
              SizedBox(height: 60,),

              Column(
                children: [

                  // Timer
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      // Icon(
                      //   Icons.timer,
                      //   color: Color(0xFFE83E63),
                      //   size: 32,
                      // ),

                      Image.asset('assets/timer.png',
                      width: 25,
                      height: 25,
                      ),

                      SizedBox(width: 3),

                      Text(
                        "0:45",
                        style: GoogleFonts.breeSerif(
                          color: Color(0xFFE83E63),
                          fontSize: 15,
                        ),
                      ),
                    ],
                  ),

                  SizedBox(height: 60),

                  // OTP FIELD
                  Padding(padding: EdgeInsets.symmetric(horizontal: 10),
                  child: 
                  PinCodeTextField(
                      appContext: context,
                      length: 4,
                      keyboardType: TextInputType.number,

                      animationType: AnimationType.none,

                      enableActiveFill: true,
                      autoFocus: true,

                      textStyle: GoogleFonts.breeSerif(
                        fontSize: 13,
                        color: Colors.black,
                      ),

                      cursorColor: Color(0xFFE83E63),

                      pinTheme: PinTheme(
                        shape: PinCodeFieldShape.box,
                        borderRadius: BorderRadius.circular(10),

                        fieldHeight: 52,
                        fieldWidth: 67,

                        borderWidth: 0.75,

                        activeColor: Color.fromARGB(124, 230, 230, 230),
                        inactiveColor: Color.fromARGB(124, 230, 230, 230),
                        selectedColor: Color(0xFFE83E63),

                        activeFillColor: Colors.white,
                        inactiveFillColor: Colors.white,
                        selectedFillColor: Colors.white,
                      ),

                      onChanged: (value) {},

                      onCompleted: (value) {
                        print(value);
                      },
                    ),
                  ),

                  SizedBox(height: 5),

                  Text(
                    "Didn’t receive OTP?",
                    style: GoogleFonts.figtree(
                      fontSize: 14,
                      color: Colors.black,
                    ),
                  ),

                  SizedBox(height: 1),

                  GestureDetector(
                    onTap: () {},
                    child: Text(
                      "Resend Code",
                      style: GoogleFonts.figtree(
                        fontSize: 14,
                        fontWeight: FontWeight.bold,
                        color: Color(0xFFE83E63),
                      ),
                    ),
                  ),
                ],
              ),

              SizedBox(height: 50),
              
              // CTA Button
              GradientButton(
                label: "Verify",
                onPressed: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(builder: (context) => const SetNewPassword()),
                  );
                },
              )
            ],
          ),
        ),
      ),
    );
  }
}

// Set New password
class SetNewPassword extends StatefulWidget {
  const SetNewPassword({super.key});

  @override
  State<SetNewPassword> createState() => _SetNewPasswordState();
}

class _SetNewPasswordState extends State<SetNewPassword> {

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      body: SafeArea(
        child: Padding(padding: EdgeInsets.symmetric(horizontal: 20),
          child: Column(
            mainAxisAlignment: .start,
            crossAxisAlignment: .start,
            children: [
              SizedBox(height: 13,),
              GoBackButton(
                label: "Go Back",
                onPressed: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(builder: (context) => const VerifyEmailPage()),
                  );
                },
              ),
            SizedBox(height: 25,),

            // Heading & Subtitle
            HeadingAndSubtitle(
              heading: "Set new Password",
              subtitle: "Create a new password",
            ),
            SizedBox(height: 180,),

            // Email
            CustomInputField(label: "Password"),
            SizedBox(height: 10,),

            // CTA Button
            GradientButton(
                label: "Login",
                onPressed: () {
                  SuccessBottomSheetPopup(
                    context, 
                    title: "Successful!", 
                    paragraph: "Your Password was updated\n successfully",
                    buttonText: "Done",
                    onPressed: () => {
                      Navigator.push(context, MaterialPageRoute(builder: (context) => const HomePage())),
                    },
                  );
                },
              )
            ],
          ),
        ),
      ),
    );
  }
}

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

void SuccessBottomSheetPopup (BuildContext context, {
  required String title,
  required String paragraph, 
  required String buttonText,
  required VoidCallback onPressed,
}){
    showModalBottomSheet(
      context: context, 
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context){
        return SafeArea(
          child: Container(
            height: MediaQuery.of(context).size.height * 0.45,
            decoration: const BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
            ),
            padding: const EdgeInsets.fromLTRB(20, 12, 20, 16),
            child: Column(
              children: [
                // Close X
                Row(
                  mainAxisAlignment: MainAxisAlignment.end,
                  children: [
                    InkWell(
                      onTap: () => Navigator.of(context).pop(),
                      borderRadius: BorderRadius.circular(999),
                      child: const CircleAvatar(
                        radius: 18,
                        backgroundColor: Color(0xFFECF0F3),
                        child: Icon(Icons.close, size: 20, color: Color(0xFFA2A2A2),),
                      ),
                    )
                  ],
                ),

                const Spacer(),
                // SizedBox(height: 10,),

                Text(
                  title,
                  textAlign: TextAlign.center,
                  style: GoogleFonts.breeSerif(
                    fontSize: 28,
                    fontWeight: FontWeight.w500,
                  ),
                ),
                const SizedBox(height: 5),
                Text(
                  paragraph,
                  textAlign: TextAlign.center,
                  style: GoogleFonts.figtree(
                    fontSize: 16,
                    color: Colors.grey.shade600,
                    fontWeight: FontWeight.w500,
                  ),
                ),

                // const Spacer(),
                SizedBox(height: 30,),

                GradientButton(label: buttonText,
                onPressed: onPressed,
                ),

                SizedBox(height: 30,),
              ],
            ),
        ));
      });
  }


// Heading & Subtitle
class HeadingAndSubtitle extends StatelessWidget{
  final String heading;
  final String subtitle;

  const HeadingAndSubtitle({
    super.key,
    required this.heading,
    required this.subtitle,
  });

  @override
  Widget build(BuildContext context){
    return Column(
      mainAxisAlignment: MainAxisAlignment.start,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // heading
        Text(heading,
        style: GoogleFonts.breeSerif(
          color: Colors.black,
          fontSize: 28
        ),
        ),

        // Subtitle
        Text(subtitle,
        style: GoogleFonts.figtree(
          color: Color(0xFFA2A2A2),
          fontSize: 17,
          fontWeight: FontWeight.bold,
          ),
        ),
      ],
    );
  }
}


// InputFormField Widget
class CustomInputField extends StatelessWidget{
  final String label;

  const CustomInputField({
    super.key,
    required this.label,
  });

  @override
  Widget build(BuildContext context){
    return TextFormField(
      style: GoogleFonts.breeSerif(
        fontSize: 15,
        color: Colors.black,
      ),

      decoration: InputDecoration(
        labelText: label,
        labelStyle: GoogleFonts.figtree(
          fontSize: 14,
          color: Color(0xFFA2A2A2),
        ),

        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(10),
          borderSide: BorderSide(
            color: Color(0xFFE6E6E6),
            width: 1.0,
          )
        ),

        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(10),
          borderSide: BorderSide(
            color: Color(0xFFF16E88),
            width: 1.0,
          )
        ),

        contentPadding: EdgeInsets.symmetric(
          horizontal: 22,
          vertical: 13,
        )
      ),
    );
  }
}

// Gradient button
class GradientButton extends StatelessWidget {
  final String label;
  final VoidCallback onPressed;

  const GradientButton({
    super.key,
    required this.label,
    required this.onPressed,
  });

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: double.infinity,
      height: 50,
      child: DecoratedBox(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(10),
          gradient: const LinearGradient(
            colors: [
              Color(0xFFEC3E60),
              Color(0xFFEC3E60),
              Color(0xFFFDD1D1),
            ],
          ),
        ),
        child: ElevatedButton(
          onPressed: onPressed,
          style: ElevatedButton.styleFrom(
            backgroundColor: Colors.transparent,
            shadowColor: Colors.transparent,
          ),
          child: Text(
            label,
            style: GoogleFonts.figtree(
              fontSize: 15,
              color: Colors.white,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
      ),
    );
  }
}


// Connect with Google button
class ConnectWithGoogle extends StatelessWidget{
  final VoidCallback onPressed;

  const ConnectWithGoogle({
    super.key,
    required this.onPressed
  });

  @override
  Widget build(BuildContext context){
    return SizedBox(
      width: double.infinity,
      height: 50,
      child: DecoratedBox(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(10),
          gradient: LinearGradient(
            colors: [
              Color(0xFFECF0F3),
              Color(0xFFECF0F3),
            ],
          ),
        ),
        child: ElevatedButton(
          onPressed: onPressed, 
          style: ElevatedButton.styleFrom(
            backgroundColor: Colors.transparent,
            shadowColor: Colors.transparent,
          ),
          child: Row (
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Image.asset('assets/google-icon.png',
              width: 20,
              height: 20,
              ),
              SizedBox(width: 10,),
              Text("Connect with Google",
                style: GoogleFonts.figtree(
                  fontSize: 15,
                  color: Color(0xFFEC3E60),
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
        ), 
      ), 
    );
    }
  }

// Go back button
class GoBackButton extends StatelessWidget {
  final String label;
  final VoidCallback onPressed;

  const GoBackButton({
    super.key,
    required this.label,
    required this.onPressed,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.start,
      children: [
        GestureDetector(
          onTap: onPressed,
          child: Row(
            children: [
              Image.asset(
                'assets/Arrow_back.png',
                width: 7,
                height: 12,
              ),
              const SizedBox(width: 12),
              Text(
                label,
                style: GoogleFonts.figtree(
                  fontSize: 15,
                  color: Colors.black,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}