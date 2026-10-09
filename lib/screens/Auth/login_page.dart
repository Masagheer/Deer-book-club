import 'package:deer_bookclub_app/widgets/buttons/secondary_button.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'signup_page.dart';
import 'forget_password_page.dart';
import '../homepage.dart';
import 'package:deer_bookclub_app/widgets/buttons/gradient_button.dart';
import 'package:deer_bookclub_app/widgets/buttons/connect_with_google_button.dart';
import 'package:deer_bookclub_app/widgets/Fields/custom_input_field.dart';
import 'package:deer_bookclub_app/services/auth_social_service.dart';


class LoginPage extends StatefulWidget {
  const LoginPage({super.key});

  @override
  State<LoginPage> createState() => _LoginPageState();
}

class _LoginPageState extends State<LoginPage> {
  final emailController = TextEditingController();
  final passwordController = TextEditingController();

  // catch errors
  // String? usernameError;
  String? emailError;
  String? passwordError;

  // get current session - if there is session, login user immedietly
  final currentSession = Supabase.instance.client.auth.currentSession;

  // before the page loads, see if session exists, if it exists, log in the user immedietly and send to homepage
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

  // login function using supabase signinwithpassword function
  Future<bool> login() async {
    try {
      final response =
          await Supabase.instance.client.auth.signInWithPassword(
        email: emailController.text.trim(),
        password: passwordController.text,
      );

      print("LOGIN USER: ${response.user}");
      print("LOGIN SESSION: ${response.session}");

      return response.session != null;
    } on AuthException catch (e) {
      print("LOGIN ERROR: ${e.message}");

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(e.message),
          ),
        );
      }

      return false;
    } catch (e) {
      print("UNKNOWN LOGIN ERROR: $e");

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

  Future<bool> signInWithOAuth() async{
    try{
      final response = Supabase.instance.client.auth.signInWithOAuth(
        OAuthProvider.google,
        redirectTo: 'io.deerbookclub://login-callback/',
      );

      return response;
    } on AuthException catch(e){

      if(mounted){
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(e.message))
        );
      }

      return false;

    } catch (e){

      if (mounted){
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text("Something went wrong"))
        );
      }

      return false;
    }
  }

  // validate fields here - any errors should be added here
  bool validateFields() {
    setState(() {

      final email = emailController.text.trim();
      if (email.isEmpty) {
        emailError = "Email must not be empty";
      } else if (!RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$').hasMatch(email)) {
        emailError = "Enter a valid email address";
      } else {
        emailError = null;
      }

      passwordError = passwordController.text.length < 6
          ? "Password must be at least 6 characters"
          : null;
    });

    return emailError == null && passwordError == null;
  }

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

              GradientButton(
                label: "Login", 
                onPressed: () async {
                  final success = await login();

                  if (!success || !mounted) {
                    return;
                  }

                  Navigator.pushAndRemoveUntil(
                    context,
                    MaterialPageRoute(
                      builder: (context) => const HomePage(),
                    ),
                    (route) => false,
                  );
                },
              ),

              SizedBox(height: 10,),

              ConnectWithGoogle(
                onPressed: () async {
                  try {
                    await SocialAuthService.signInWithGoogle();
                  } catch (e) {
                    ScaffoldMessenger.of(context)
                        .showSnackBar(SnackBar(content: Text('Google sign-in failed: $e')));
                  }
                }
              ),

              // SecondaryButton(
              //   label: "Sign Up", 
              //   onPressed: (){
              //     Navigator.push(
              //       context, 
              //       MaterialPageRoute(
              //         builder: (context) => const SignUpPage(), 
              //       ),
              //     );
              //   }
              // ),
              
              // ConnectWithGoogle(
              //   onPressed: () async {
              //     final success = await signInWithOAuth();

              //     if (!success || !mounted) {
              //       return;
              //     }

              //     Navigator.pushAndRemoveUntil(
              //       context,
              //       MaterialPageRoute(
              //         builder: (context) => const HomePage(),
              //       ),
              //       (route) => false,
              //     );
              //   },
              // ),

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
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
