import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

// Connect with Google button
class ConnectWithGoogle extends StatelessWidget{
  final VoidCallback onPressed;

  const ConnectWithGoogle({
    super.key,
    required this.onPressed
  });

  @override
  Widget build(BuildContext context){
    return SizedBox(
      width: double.infinity,
      height: 50,
      child: DecoratedBox(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(10),
          gradient: LinearGradient(
            colors: [
              Color(0xFFECF0F3),
              Color(0xFFECF0F3),
            ],
          ),
        ),
        child: ElevatedButton(
          onPressed: onPressed, 
          style: ElevatedButton.styleFrom(
            backgroundColor: Colors.transparent,
            shadowColor: Colors.transparent,
          ),
          child: Row (
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Image.asset('assets/google-icon.png',
              width: 20,
              height: 20,
              ),
              SizedBox(width: 10,),
              Text("Connect with Google",
                style: GoogleFonts.figtree(
                  fontSize: 15,
                  color: Color(0xFFEC3E60),
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
        ), 
      ), 
    );
    }
  }