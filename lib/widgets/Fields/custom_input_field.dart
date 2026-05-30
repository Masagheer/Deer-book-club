import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

// InputFormField Widget
class CustomInputField extends StatelessWidget{
  final String label;

  const CustomInputField({
    super.key,
    required this.label,
  });

  @override
  Widget build(BuildContext context){
    return TextFormField(
      style: GoogleFonts.breeSerif(
        fontSize: 15,
        color: Colors.black,
      ),

      decoration: InputDecoration(
        labelText: label,
        labelStyle: GoogleFonts.figtree(
          fontSize: 14,
          color: Color(0xFFA2A2A2),
        ),

        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(10),
          borderSide: BorderSide(
            color: Color(0xFFE6E6E6),
            width: 1.0,
          )
        ),

        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(10),
          borderSide: BorderSide(
            color: Color(0xFFF16E88),
            width: 1.0,
          )
        ),

        contentPadding: EdgeInsets.symmetric(
          horizontal: 22,
          vertical: 13,
        )
      ),
    );
  }
}

// InputFormField Widget
class PlainInputField extends StatelessWidget{
  final String placeholder;

  const PlainInputField({
    super.key,
    required this.placeholder,
  });

  @override
  Widget build(BuildContext context){
    return TextFormField(
      style: GoogleFonts.breeSerif(
        fontSize: 15,
        color: Colors.black,
      ),

      decoration: InputDecoration(
        hintText: placeholder,
        hintStyle: GoogleFonts.figtree(
          fontSize: 14,
          color: Color(0xFFA2A2A2),
        ),

        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(10),
          borderSide: BorderSide(
            color: Color(0xFFE6E6E6),
            width: 1.0,
          )
        ),

        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(10),
          borderSide: BorderSide(
            color: Color(0xFFF16E88),
            width: 1.0,
          )
        ),

        contentPadding: EdgeInsets.symmetric(
          horizontal: 22,
          vertical: 13,
        )
      ),
    );
  }
}
