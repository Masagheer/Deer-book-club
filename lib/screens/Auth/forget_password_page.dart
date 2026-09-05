import 'package:deer_bookclub_app/screens/Auth/set_new_password_page.dart';
import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'verify_email_page.dart';
import 'package:deer_bookclub_app/widgets/buttons/go_back_button.dart';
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
  final emailController = TextEditingController();

  String? emailError;

  Future<bool> resetPassword() async {
    try {
      await Supabase.instance.client.auth.resetPasswordForEmail(
        emailController.text.trim(),
        redirectTo: 'io.deerbookclub://reset-password/',
      );

      return true;
    } on AuthException catch (e) {
      print("RESET PASSWORD ERROR: ${e.message}");

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(e.message),
          ),
        );
      }

      return false;
    } catch (e) {
      print("UNKNOWN ERROR: $e");

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text("Something went wrong."),
          ),
        );
      }

      return false;
    }
  }

  // bool ValidateFields(){
  //   setState((){
  //     final email = emailController.text.trim();
  //     if (email.isEmpty) {
  //       emailError = "Email must not be empty";
  //     } else if (!RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$').hasMatch(email)) {
  //       emailError = "Enter a valid email address";
  //     } else {
  //       emailError = null;
  //     }
  //   });

  //   return emailError == null;
  // }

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
                heading: "Enter your Email",
                subtitle: "Enter the email linked to your account",
              ),
              SizedBox(height: 180,),

              // Email
              CustomInputField(
                textController: emailController,
                label: "Email"
              ),
              SizedBox(height: 10,),

              // CTA Button
              GradientButton(
                label: "Enter",
                onPressed: () async {
                  final success = await resetPassword();

                  if (!success || !mounted) return;

                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (context) => const SetNewPassword(),
                    ),
                  );
                },
              ),

              // GradientButton(
              //     label: "Enter",
              //     onPressed: () async {
              //       if (!validateFields()) return;
              //       await resetPassword();

              //       if(mounted){
              //         Navigator.push(
              //           context,
              //           MaterialPageRoute(
              //             builder: (context) => const SetNewPassword()),
              //         );
              //       }
              //       ;
              //     },
              //   )
              ],
            ),
        ),
      ),
    );
  }
}