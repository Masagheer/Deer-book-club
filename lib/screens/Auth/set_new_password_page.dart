import 'package:flutter/material.dart';
import 'verify_email_page.dart';
import '../homepage.dart';
import 'package:deer_bookclub_app/widgets/popups/bottom_sheet_popup.dart';
import 'package:deer_bookclub_app/widgets/headers/page_heading.dart';
import 'package:deer_bookclub_app/widgets/Fields/custom_input_field.dart';
import 'package:deer_bookclub_app/widgets/buttons/gradient_button.dart';
import 'package:deer_bookclub_app/widgets/buttons/go_back_button.dart';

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