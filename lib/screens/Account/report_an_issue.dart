import 'package:flutter/material.dart';
import 'package:deer_bookclub_app/widgets/headers/go_back_header_tab.dart';
import 'package:deer_bookclub_app/widgets/headers/page_heading.dart';
import 'package:deer_bookclub_app/widgets/buttons/gradient_button.dart';
import 'package:deer_bookclub_app/widgets/Fields/custom_input_field.dart';
import 'package:deer_bookclub_app/widgets/Fields/textarea_field.dart';
import 'package:google_fonts/google_fonts.dart';

class ReportAnIssuePage extends StatelessWidget{
  const ReportAnIssuePage({
      super.key,
    });

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      body: Stack(
        children: [
          SafeArea(
            child: Padding(
              padding: EdgeInsetsGeometry.only(top: 70, left: 30, right: 30),
              child: SingleChildScrollView(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.start,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Heading & Subtitle
                    HeadingAndSubtitle(
                      heading: "Bug Report",
                      subtitle: "What went wrong?",
                    ),
                    SizedBox(height: 60,),

                    Column(
                      children: [
                        CustomInputField(label:"Report Title"),
                        SizedBox(height: 20,),
                        CustomTextareaField(label: "Report Description", controller: TextEditingController(),),
                        Container(
                          child: Text("*The more details you provide, the easier it is for us to fix the issue.",
                          style: GoogleFonts.figtree(
                            fontSize: 13,
                            color: Color(0xFFA2A2A2),
                            fontStyle: FontStyle.italic,
                          ),
                          ),
                        ),
                      ],
                    ),

                    SizedBox(height: 50),
                    
                    // CTA Button
                    GradientButton(
                      label: "Submit Report",
                      onPressed: () {
                        Navigator.pop(context);
                      },
                    )
                    
                  ],
                ),
              ),
            ),
          ),

          // HEADER
          GoBackHeaderTab(
            pageName: "Report an Issue",
            goBackLabel: "Cancel",
            onPressed: () {
              Navigator.pop(context);
            },
          ),
        ],
      ),
    );
  }
}