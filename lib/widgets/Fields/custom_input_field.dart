import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

// InputFormField Widget
class CustomInputField extends StatelessWidget{
  final String label;
  final TextEditingController? textController;
  final bool enableError;
  final String? errorMessage;
  final bool obscureText;

  const CustomInputField({
    super.key,
    required this.label,
    this.textController,
    this.enableError = false,
    this.errorMessage,
    this.obscureText = false,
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

        // errors
        errorText: enableError ? errorMessage : null,
        errorMaxLines: 2,
        errorStyle: GoogleFonts.figtree(
          fontSize: 12,
          color: const Color(0xFFE7425A),
        ),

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

        // Red border when there's an error and field isn't focused
        errorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(10),
          borderSide: const BorderSide(
            color: Color(0xFFE7425A),
            width: 1.2,
          ),
        ),

        // Red border when there's an error and field IS focused
        focusedErrorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(10),
          borderSide: const BorderSide(
            color: Color(0xFFE7425A),
            width: 1.4,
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
