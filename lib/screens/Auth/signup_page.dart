// import 'package:deer_bookclub_app/widgets/buttons/secondary_button.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'login_page.dart';
import '../homepage.dart';
// import 'package:deer_bookclub_app/services/auth_social_service.dart';
import 'package:deer_bookclub_app/screens/Auth/check_email_page.dart';
import 'package:deer_bookclub_app/screens/Auth/verify_email_page.dart';
import 'package:deer_bookclub_app/widgets/headers/page_heading.dart';
import 'package:deer_bookclub_app/widgets/Fields/custom_input_field.dart';
import 'package:deer_bookclub_app/widgets/buttons/gradient_button.dart';
import 'package:deer_bookclub_app/widgets/buttons/secondary_button.dart';
import 'package:deer_bookclub_app/widgets/theme/app_colors.dart';
// import 'package:deer_bookclub_app/widgets/buttons/connect_with_google_button.dart';

// Sign Up Page
class SignUpPage extends StatefulWidget {
  const SignUpPage({super.key});

  @override
  State<SignUpPage> createState() => _SignPageState();
}

class _SignPageState extends State<SignUpPage> {
  final usernameController = TextEditingController();
  final emailController = TextEditingController();
  final passwordController = TextEditingController();

  String? usernameError;
  String? emailError;
  String? passwordError;

  final currentSession = Supabase.instance.client.auth.currentSession;

  // if there is current session, then login immedietly and send to homepage.
  @override
  void initState(){
    super.initState();
    if (currentSession != null){
      WidgetsBinding.instance.addPostFrameCallback((_) {
        // before the page loads completely
        if (!mounted) return;
        Navigator.pushAndRemoveUntil(
          context, 
          MaterialPageRoute(
            builder: (context) => const HomePage(),
          ), 
          (route) => false,
        );
      });
    }
  }

  bool validateFields() {
    setState(() {
      usernameError = usernameController.text.trim().isEmpty
          ? "Username must not be empty"
          : null;

      final username = usernameController.text.trim();
      if (username.length < 3) {
        usernameError = "Username must be at least 3 characters";
      } else if (username.length > 20) {
        usernameError = "Username must be 20 characters or less";
      } else {
        usernameError = null;
      }

      final email = emailController.text.trim();
      if (email.isEmpty) {
        emailError = "Email must not be empty";
      } else if (!RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$').hasMatch(email)) {
        emailError = "Enter a valid email address";
      } else {
        emailError = null;
      }

      final pw = passwordController.text;
      if (pw.length < 8) {
        passwordError = "Password must be at least 8 characters";
      } else if (pw.length > 72) {
        passwordError = "Password must be 72 characters or less";
      } else {
        passwordError = null;
      }

      // passwordError = passwordController.text.length < 6
      //     ? "Password must be at least 6 characters"
      //     : null;
    });

    return usernameError == null && emailError == null && passwordError == null;
  }

  Future<bool> signUpFunction() async {
    try {
      final response = await Supabase.instance.client.auth.signUp(
        email: emailController.text.trim(),
        password: passwordController.text,
        data: {
          'username': usernameController.text.trim(),
        },
      );

      // If the email is already registered, Supabase returns a user with no
      // identities and sends no code, so stop here instead of showing the OTP page.
      final user = response.user;
      if (user != null && (user.identities?.isEmpty ?? false)) {
        if (mounted) {
          setState(() => emailError = "This email is already registered");
        }
        return false;
      }

      return true;
    } on AuthException catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(e.message)),
        );
      }
      return false;
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text("Something went wrong.")),
        );
      }
      return false;
    }
  }

  // Future<bool> signUpFunction() async {
  //   try {
  //     final response = await Supabase.instance.client.auth.signUp(
  //       email: emailController.text.trim(),
  //       password: passwordController.text,
  //       data: {
  //         'username': usernameController.text.trim(),
  //       },
  //       emailRedirectTo: 'io.deerbookclub://login-callback/',
  //     );

  //     print(response);
  //     print("USERNAME: ${response.user}");
  //     print("SESSION: ${response.session}");
  //     print("EMAIL CONFIRMED: ${response.user?.emailConfirmedAt}");

  //     return true;
  //   } on AuthException catch (e) {
  //     print("SIGN UP ERROR: ${e.message}");

  //     if (mounted) {
  //       ScaffoldMessenger.of(context).showSnackBar(
  //         SnackBar(
  //           content: Text(e.message),
  //         ),
  //       );
  //     }

  //     return false;
  //   } catch (e) {
  //     print("UNKNOWN ERROR: $e");

  //     if (mounted) {
  //       ScaffoldMessenger.of(context).showSnackBar(
  //         const SnackBar(
  //           content: Text("Something went wrong."),
  //         ),
  //       );
  //     }

  //     return false;
  //   }
  // }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: context.colors.page,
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
              CustomInputField(
                label: "Username",
                textController: usernameController,
                enableError: usernameError != null,
                errorMessage: usernameError,
              ),
              SizedBox(height:12,),

              // Email
              CustomInputField(
                label: "Email",
                textController: emailController,
                enableError: emailError != null,
                errorMessage: emailError,
                ),
              SizedBox(height:12,),

              // Password
              CustomInputField(
                label: "Password",
                textController: passwordController,
                obscureText: true,
                enableError: passwordError != null,
                errorMessage: passwordError,
                ),
              SizedBox(height: 50,),

              // CTA Button
              // register button
              GradientButton(
                label: "Register",
                onPressed: () async {
                  if (!validateFields()) {
                    return;
                  }

                  final success = await signUpFunction();

                  if (!success || !mounted) {
                    return;
                  }

                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (context) => VerifyEmailPage(
                        email: emailController.text.trim(),
                        type: OtpType.signup,
                      ),
                    ),
                  );

                  // Navigator.push(
                  //   context,
                  //   MaterialPageRoute(
                  //     builder: (context) => const CheckEmailPage(),
                  //   ),
                  // );
                },
              ),

              // GradientButton(
              //   label: "Register",
              //   onPressed: () async {
              //     if (usernameController.text.trim().isEmpty ||
              //         emailController.text.trim().isEmpty ||
              //         passwordController.text.isEmpty
              //     ){
              //       print("please fill in all the details");
              //       return;
              //     }

              //     await signUpFunction();

              //     // navigate to homepage
              //     // Navigator.push(
              //     //   context,
              //     //   MaterialPageRoute(builder: (context) => const HomePage()),
              //     // );
              //   },
              // ),
              SizedBox(height: 10,),
              // ConnectWithGoogle(
              //   onPressed: () async {
              //     try {
              //       await SocialAuthService.signInWithGoogle();
              //     } catch (e) {
              //       ScaffoldMessenger.of(context)
              //           .showSnackBar(SnackBar(content: Text('Google sign-in failed: $e')));
              //     }
              //   },
              // ),
              SecondaryButton(
                label: "Login", 
                onPressed: (){
                  Navigator.push(
                    context, 
                    MaterialPageRoute(
                      builder: (context) => const LoginPage(),
                    ),
                  );
                }
              ),
              // ConnectWithGoogle(onPressed: () {
              //   Navigator.push(context, MaterialPageRoute(builder: (context) => const HomePage()));
              // },),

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
                              color: context.colors.text,
                              fontSize: 14,
                              fontWeight: FontWeight.w500,
                            )
                          ),
                          TextSpan(
                            text: "Sign In",
                            style: GoogleFonts.figtree(
                              color: context.colors.accent,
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