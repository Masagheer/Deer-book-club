import 'dart:async';
import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:pin_code_fields/pin_code_fields.dart';
// import 'forget_password_page.dart';
import 'package:deer_bookclub_app/screens/homepage.dart';
import 'set_new_password_page.dart';
import 'package:deer_bookclub_app/widgets/headers/page_heading.dart';
import 'package:deer_bookclub_app/widgets/buttons/gradient_button.dart';
import 'package:deer_bookclub_app/widgets/buttons/go_back_button.dart';

// Verify email
class CheckEmailPage extends StatefulWidget {
  const CheckEmailPage({super.key});

  @override
  State<CheckEmailPage> createState() => _CheckEmailPage();
}

class _CheckEmailPage extends State<CheckEmailPage> {

  late final StreamSubscription<AuthState> _authSubscrition;

  bool _hasNavigated = false;

  @override
  void initState(){
    super.initState();

    // listen for the user becoming authenticated
    _authSubscrition = Supabase.instance.client.auth.onAuthStateChange.listen(
      (data){
        final session = data.session;

        print("AUTH EVENT: ${data.event}");
        print("SESSION: ${session}");

        if(session != null){
          _goToHome();
        }
      },
      onError: (error, stackTrace){
        print("AUTH ERROR: ${error}");
      }
    );

    if (Supabase.instance.client.auth.currentSession != null){
      _goToHome();
    }
  }

  void _goToHome(){
    if (_hasNavigated || !mounted) return;
    
    _hasNavigated = true;

    Navigator.pushAndRemoveUntil(
      context, 
      MaterialPageRoute(
        builder: (context) => const HomePage(),
      ), 
      (route) => false,
    );
  }

  @override
  void dispose(){
    _authSubscrition.cancel();
    super.dispose();
  }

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
                  Navigator.pop(context);
                  // Navigator.push(
                  //   context,
                  //   MaterialPageRoute(builder: (context) => const ForgetPassword()),
                  // );
                },
              ),
              SizedBox(height: 25,),
              
              // Heading & Subtitle
              HeadingAndSubtitle(
                heading: "Check your Mailbox",
                subtitle: "We sent a confirmation link, click it to verify your email",
              ),
              SizedBox(height: 60,),

              // Column(
              //   children: [

              //     // Timer
              //     Row(
              //       mainAxisAlignment: MainAxisAlignment.center,
              //       children: [
              //         // Icon(
              //         //   Icons.timer,
              //         //   color: Color(0xFFE83E63),
              //         //   size: 32,
              //         // ),

              //         Image.asset('assets/timer.png',
              //         width: 25,
              //         height: 25,
              //         ),

              //         SizedBox(width: 3),

              //         Text(
              //           "0:45",
              //           style: GoogleFonts.breeSerif(
              //             color: Color(0xFFE83E63),
              //             fontSize: 15,
              //           ),
              //         ),
              //       ],
              //     ),

              //     SizedBox(height: 60),

              //     // OTP FIELD
              //     Padding(padding: EdgeInsets.symmetric(horizontal: 10),
              //     child: 
              //     PinCodeTextField(
              //         appContext: context,
              //         length: 6,
              //         keyboardType: TextInputType.number,

              //         animationType: AnimationType.none,

              //         enableActiveFill: true,
              //         autoFocus: true,

              //         textStyle: GoogleFonts.breeSerif(
              //           fontSize: 13,
              //           color: Colors.black,
              //         ),

              //         cursorColor: Color(0xFFE83E63),

              //         pinTheme: PinTheme(
              //           shape: PinCodeFieldShape.box,
              //           borderRadius: BorderRadius.circular(10),

              //           fieldHeight: 52,
              //           fieldWidth: 67,

              //           borderWidth: 0.75,

              //           activeColor: Color.fromARGB(124, 230, 230, 230),
              //           inactiveColor: Color.fromARGB(124, 230, 230, 230),
              //           selectedColor: Color(0xFFE83E63),

              //           activeFillColor: Colors.white,
              //           inactiveFillColor: Colors.white,
              //           selectedFillColor: Colors.white,
              //         ),

              //         onChanged: (value) {},

              //         onCompleted: (value) {
              //           print(value);
              //         },
              //       ),
              //     ),

              //     SizedBox(height: 5),

              //     Text(
              //       "Didn’t receive OTP?",
              //       style: GoogleFonts.figtree(
              //         fontSize: 14,
              //         color: Colors.black,
              //       ),
              //     ),

              //     SizedBox(height: 1),

              //     GestureDetector(
              //       onTap: () {},
              //       child: Text(
              //         "Resend Code",
              //         style: GoogleFonts.figtree(
              //           fontSize: 14,
              //           fontWeight: FontWeight.bold,
              //           color: Color(0xFFE83E63),
              //         ),
              //       ),
              //     ),
              //   ],
              // ),

              SizedBox(height: 50),
              
              // CTA Button
              // GradientButton(
              //   label: "Verify",
              //   onPressed: () {
              //     Navigator.push(
              //       context,
              //       MaterialPageRoute(builder: (context) => const SetNewPassword()),
              //     );
              //   },
              // )
            ],
          ),
        ),
      ),
    );
  }
}