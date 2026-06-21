import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:pin_code_fields/pin_code_fields.dart';
import 'forget_password_page.dart';
import 'set_new_password_page.dart';
import 'package:deer_bookclub_app/widgets/headers/page_heading.dart';
import 'package:deer_bookclub_app/widgets/buttons/gradient_button.dart';
import 'package:deer_bookclub_app/widgets/buttons/go_back_button.dart';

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