import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

// Connect with Google button
class SecondaryButton extends StatelessWidget{
  final String label;
  final VoidCallback onPressed;

  const SecondaryButton({
    super.key,
    required this.label,
    required this.onPressed,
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
              Flexible(
                child: Text(label,
                  textAlign: TextAlign.center,
                  style: GoogleFonts.figtree(
                    fontSize: 15,
                    color: Color(0xFFEC3E60),
                    fontWeight: FontWeight.w600,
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