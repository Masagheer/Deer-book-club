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
  final passwordController = TextEditingController();

  Future<void> updatePassword() async {
    try {
      print("CURRENT SESSION: ${Supabase.instance.client.auth.currentSession}");
      print("CURRENT USER: ${Supabase.instance.client.auth.currentUser}");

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
    } catch (e) {
      print("UNKNOWN PASSWORD ERROR: $e");

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text("Something went wrong."),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const SizedBox(height: 13),

              GoBackButton(
                label: "Go Back",
                onPressed: () {
                  Navigator.pop(context);
                },
              ),

              const SizedBox(height: 25),

              HeadingAndSubtitle(
                heading: "Set new Password",
                subtitle: "Create a new password",
              ),

              const SizedBox(height: 180),

              CustomInputField(
                label: "Password",
                textController: passwordController,
                obscureText: true,
              ),

              const SizedBox(height: 10),

              GradientButton(
                label: "Update Password",
                onPressed: () async {
                  if (passwordController.text.length < 6) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(
                        content: Text(
                          "Password must be at least 6 characters",
                        ),
                      ),
                    );
                    return;
                  }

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