import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

// InputFormField Widget
class CustomInputField extends StatelessWidget{
  final String label;
  final TextEditingController? textController;

  const CustomInputField({
    super.key,
    required this.label,
    this.textController,
  });

  @override
  Widget build(BuildContext context){
    return TextFormField(
      controller: textController,
      style: GoogleFonts.breeSerif(
        fontSize: 15,
        color: Colors.black,
      ),

      decoration: InputDecoration(
        labelText: label,

        labelStyle: GoogleFonts.figtree(
          fontSize: 14,
          color: const Color(0xFFA2A2A2),
        ),

        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(10),
          borderSide: const BorderSide(
            color: Color(0xFFE6E6E6),
            width: 1.2,
          ),
        ),

        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(10),
          borderSide: const BorderSide(
            color: Color(0xFFF16E88),
            width: 1.2,
          ),
        ),

        contentPadding: const EdgeInsets.symmetric(
          horizontal: 22,
          vertical: 13,
        ),
      ),
    );
  }
}

class PlainInputField extends StatelessWidget{
  final String placeholder;
  final VoidCallback onClose;

  const PlainInputField({
    super.key,
    required this.placeholder,
    required this.onClose,
  });

  @override
  Widget build(BuildContext context){
    return Stack(
      children: [
        TextFormField(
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
            ),

            suffixIcon: IconButton(
              onPressed: onClose, 
              icon: Icon(Icons.close,
              size: 18,
              color: Color(0xFFE74265),
              )
            ),
          ),
        ),

        // Positioned(
        //   top: 25,
        //   right: 50,
        //   child: 
        //   GestureDetector(
        //       child: SvgPicture.asset('assets/svgs/close.svg',
        //       width: 16,
        //       height: 16,
        //     ),
        //   )
        // ),
      ],
    );
  }
}
