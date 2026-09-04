import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'signup_page.dart';
import 'forget_password_page.dart';
import '../homepage.dart';
import 'package:deer_bookclub_app/widgets/buttons/gradient_button.dart';
import 'package:deer_bookclub_app/widgets/buttons/connect_with_google_button.dart';
import 'package:deer_bookclub_app/widgets/Fields/custom_input_field.dart';


class LoginPage extends StatefulWidget {
  const LoginPage({super.key});

  @override
  State<LoginPage> createState() => _LoginPageState();
}

class _LoginPageState extends State<LoginPage> {
  final emailController = TextEditingController();
  final passwordController = TextEditingController();

  String? usernameError;
  String? emailError;
  String? passwordError;

  final currentSession = Supabase.instance.client.auth.currentSession;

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

  Future<void> login() async {
    try {
      await Supabase.instance.client.auth.signInWithPassword(
        email: emailController.text.trim(),
        password: passwordController.text,
      );

      if (mounted) {
        Navigator.pushAndRemoveUntil(
          context,
          MaterialPageRoute(builder: (context) => HomePage()),
          (route) => false,
        );
      }
    } on AuthException catch (e) {
      print(e.message);
    } catch (e) {
      print(e);
    }
  }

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

              // TextFormField(
              //   controller: emailController,
              //   style: GoogleFonts.breeSerif(
              //     fontSize: 15,
              //     color: Colors.black,
              //   ),

              //   decoration: InputDecoration(
              //     labelText: "Email",

              //     labelStyle: GoogleFonts.figtree(
              //       fontSize: 14,
              //       color: const Color(0xFFA2A2A2),
              //     ),

              //     enabledBorder: OutlineInputBorder(
              //       borderRadius: BorderRadius.circular(10),
              //       borderSide: const BorderSide(
              //         color: Color(0xFFE6E6E6),
              //         width: 1.2,
              //       ),
              //     ),

              //     focusedBorder: OutlineInputBorder(
              //       borderRadius: BorderRadius.circular(10),
              //       borderSide: const BorderSide(
              //         color: Color(0xFFF16E88),
              //         width: 1.2,
              //       ),
              //     ),

              //     contentPadding: const EdgeInsets.symmetric(
              //       horizontal: 22,
              //       vertical: 13,
              //     ),
              //   ),
              // ),

              SizedBox(height:12,),

              // Password
              CustomInputField(
                label: "Password",
                textController: passwordController,
                obscureText: true,
                enableError: passwordError != null,
                errorMessage: passwordError,
              ),

              // TextFormField(
              //   controller: passwordController,
              //   style: GoogleFonts.breeSerif(
              //     fontSize: 15,
              //     color: Colors.black,
              //   ),

              //   decoration: InputDecoration(
              //     labelText: "Password",
              //     labelStyle: GoogleFonts.figtree(
              //       fontSize: 14,
              //       color: Color(0xFFA2A2A2),
              //     ),

              //     enabledBorder: OutlineInputBorder(
              //       borderRadius: BorderRadius.circular(10),
              //       borderSide: BorderSide(
              //         color: Color(0xFFE6E6E6),
              //         width: 1.0,
              //       )
              //     ),

              //     focusedBorder: OutlineInputBorder(
              //       borderRadius: BorderRadius.circular(10),
              //       borderSide: BorderSide(
              //         color: Color(0xFFF16E88),
              //         width: 1.0,
              //       )
              //     ),

              //     contentPadding: EdgeInsets.symmetric(
              //       horizontal: 22,
              //       vertical: 13,
              //     )
              //   ),
              // ),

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

              GradientButton(label: "Login", onPressed: (){
                login();
                // Navigator.push(context,
                // MaterialPageRoute(builder: (context) => const HomePage()));
              }),

              SizedBox(height: 10,),
              
              ConnectWithGoogle(onPressed: (){
                Navigator.push(context, 
                  MaterialPageRoute(builder: (context) => const HomePage())
                );
              }),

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
