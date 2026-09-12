import 'dart:async';
import 'package:flutter/material.dart';
import 'package:deer_bookclub_app/widgets/headers/page_heading.dart';
import 'package:deer_bookclub_app/widgets/buttons/go_back_button.dart';
import 'package:deer_bookclub_app/widgets/buttons/gradient_button.dart';
import 'package:deer_bookclub_app/widgets/Fields/custom_input_field.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:deer_bookclub_app/services/profile_cache_service.dart';

class ConnectGoodreads extends StatefulWidget {
  const ConnectGoodreads({super.key});

  @override
  State<ConnectGoodreads> createState() => _ConnectGoodreadsPage();
}

class _ConnectGoodreadsPage extends State<ConnectGoodreads> {
  final goodreadsUrl = TextEditingController();
  String? urlError;

  Future<bool> SaveGoodreadsUrl() async {
    final user = Supabase.instance.client.auth.currentUser;

    if (user == null) {
      return false;
    }

    final url = goodreadsUrl.text.trim();

    if (!url.startsWith('https://www.goodreads.com/user/show/')) {
      setState(() {
        urlError = "Please enter a valid Goodreads profile URL";
      });
      return false;
    }

    setState(() {
      urlError = null;
    });

    final updates = {
      'goodreads_url': url,
    };

    final updatedProfile = await Supabase.instance.client
        .from('profiles')
        .update(updates)
        .eq('id', user.id)
        .select()
        .single();

    updatedProfile['email'] = user.email;

    await ProfileCacheService.save(user.id, updatedProfile);

    print("PROFILE SAVED");
    print("GOODREADS URL SAVED: $url");

    return true;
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
                heading: "Connect to Goodreads",
                subtitle: "Go to Goodreads, click on share profile and add the goodreads URL to your account",
              ),
              SizedBox(height: 60,),
                            // Email
              CustomInputField(
                textController: goodreadsUrl,
                label: "Goodreads Url",
                enableError: urlError != null,
                errorMessage: urlError,
              ),
              SizedBox(height: 10,),

              // CTA Button
              GradientButton(
                label: "Enter",
                onPressed: () async {
                  await SaveGoodreadsUrl();

                  if (urlError == null) {
                    Navigator.pop(context);
                  }
                },
              ),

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