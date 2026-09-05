import 'dart:async';
import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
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

  late final StreamSubscription<AuthState> _authSubscription;
  final passwordController = TextEditingController();

  @override
  void initState() {
    super.initState();

    _authSubscription = Supabase.instance.client.auth.onAuthStateChange.listen(
      (data) {
        print("AUTH EVENT: ${data.event}");

        if (data.event == AuthChangeEvent.passwordRecovery) {
          Navigator.push(
            context,
            MaterialPageRoute(
              builder: (context) => const SetNewPassword(),
            ),
          );
        }
      },
      onError: (error, stackTrace) {
        print("AUTH ERROR: $error");
      },
    );
  }

  @override
  void dispose() {
    _authSubscription.cancel();
    super.dispose();
  }

  Future<void> updatePassword() async {
    try {
      await Supabase.instance.client.auth.updateUser(
        UserAttributes(
          password: passwordController.text,
        ),
      );

      if (!mounted) return;

      SuccessBottomSheetPopup(
        context,
        title: "Successful!",
        paragraph: "Your Password was updated\nsuccessfully",
        buttonText: "Done",
        onPressed: () {
          Navigator.pushAndRemoveUntil(
            context,
            MaterialPageRoute(
              builder: (context) => const HomePage(),
            ),
            (route) => false,
          );
        },
      );
    } on AuthException catch (e) {
      print("PASSWORD UPDATE ERROR: ${e.message}");

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(e.message),
        ),
      );
    }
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
            CustomInputField(
              label: "Password",
              textController: passwordController,
              obscureText: true,
            ),
            SizedBox(height: 10,),

            // CTA Button
            GradientButton( 
              label: "Update Password", 
              onPressed: () async { 
                await updatePassword(); 
                }, 
              ),
            ],
          ),
        ),
      ),
    );
  }
}