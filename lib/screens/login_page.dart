import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'signup_page.dart';
import 'forget_password_page.dart';
import 'homepage.dart';
import 'package:deer_bookclub_app/widgets/gradient_button.dart';
import 'package:deer_bookclub_app/widgets/connect_with_google_button.dart';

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
