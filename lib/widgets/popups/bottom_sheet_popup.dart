import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:deer_bookclub_app/widgets/buttons/gradient_button.dart';

void SuccessBottomSheetPopup (BuildContext context, {
  required String title,
  required String paragraph, 
  required String buttonText,
  required VoidCallback onPressed,
}){
    showModalBottomSheet(
      context: context, 
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context){
        return SafeArea(
          child: Container(
            height: MediaQuery.of(context).size.height * 0.45,
            decoration: const BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
            ),
            padding: const EdgeInsets.fromLTRB(20, 12, 20, 16),
            child: Column(
              children: [
                // Close X
                Row(
                  mainAxisAlignment: MainAxisAlignment.end,
                  children: [
                    InkWell(
                      onTap: () => Navigator.of(context).pop(),
                      borderRadius: BorderRadius.circular(999),
                      child: const CircleAvatar(
                        radius: 18,
                        backgroundColor: Color(0xFFECF0F3),
                        child: Icon(Icons.close, size: 20, color: Color(0xFFA2A2A2),),
                      ),
                    )
                  ],
                ),

                const Spacer(),
                // SizedBox(height: 10,),

                Text(
                  title,
                  textAlign: TextAlign.center,
                  style: GoogleFonts.breeSerif(
                    fontSize: 28,
                    fontWeight: FontWeight.w500,
                  ),
                ),
                const SizedBox(height: 5),
                Text(
                  paragraph,
                  textAlign: TextAlign.center,
                  style: GoogleFonts.figtree(
                    fontSize: 16,
                    color: Colors.grey.shade600,
                    fontWeight: FontWeight.w500,
                  ),
                ),

                // const Spacer(),
                SizedBox(height: 30,),

                GradientButton(label: buttonText,
                onPressed: onPressed,
                ),

                SizedBox(height: 30,),
              ],
            ),
        ));
      });
  }