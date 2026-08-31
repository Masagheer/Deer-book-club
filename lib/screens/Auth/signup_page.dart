import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'login_page.dart';
import '../homepage.dart';
import 'package:deer_bookclub_app/widgets/headers/page_heading.dart';
import 'package:deer_bookclub_app/widgets/Fields/custom_input_field.dart';
import 'package:deer_bookclub_app/widgets/buttons/gradient_button.dart';
import 'package:deer_bookclub_app/widgets/buttons/connect_with_google_button.dart';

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

  Future<void> signUpFunction() async{
    // call the signUp function from Supabase
    final response = await Supabase.instance.client.auth.signUp(
      // required parameters are email and password
      email: emailController.text.trim(),
      password: passwordController.text,

      // extra parameters other than email and password
      data:{
        'username': usernameController.text.trim()
      }
    );
    
    print(response);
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
                ),
              SizedBox(height:12,),

              // Email
              CustomInputField(
                label: "Email",
                textController: emailController,
                ),
              SizedBox(height:12,),

              // Gender
              // CustomInputField(label: "Gender"),
              // SizedBox(height:12,),

              // Password
              CustomInputField(
                label: "Password",
                textController: passwordController,
                ),
              SizedBox(height: 50,),

              // CTA Button
              GradientButton(
                label: "Register",
                onPressed: () async {
                  if (usernameController.text.trim().isEmpty ||
                      emailController.text.trim().isEmpty ||
                      passwordController.text.isEmpty
                  ){
                    print("please fill in all the details");
                    return;
                  }

                  await signUpFunction();

                  // navigate to homepage
                  // Navigator.push(
                  //   context,
                  //   MaterialPageRoute(builder: (context) => const HomePage()),
                  // );
                },
              ),
              SizedBox(height: 10,),
              ConnectWithGoogle(onPressed: () {
                Navigator.push(context, MaterialPageRoute(builder: (context) => const HomePage()));
              },),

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
                              color: Colors.black,
                              fontSize: 14,
                              fontWeight: FontWeight.w500,
                            )
                          ),
                          TextSpan(
                            text: "Sign In",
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