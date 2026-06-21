import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:deer_bookclub_app/screens/Auth/login_page.dart';
import 'verify_email_page.dart';
import 'package:deer_bookclub_app/widgets/headers/page_heading.dart';
import 'package:deer_bookclub_app/widgets/Fields/custom_input_field.dart';
import 'package:deer_bookclub_app/widgets/buttons/gradient_button.dart';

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