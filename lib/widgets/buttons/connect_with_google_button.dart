import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:deer_bookclub_app/widgets/theme/app_colors.dart';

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
          borderRadius: BorderRadius.circular(12),
          gradient: LinearGradient(
            colors: [
              context.colors.softFill,
              context.colors.softFill,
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
                  color: context.colors.accent,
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