import 'package:deer_bookclub_app/widgets/Fields/textarea_field.dart';
import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:google_fonts/google_fonts.dart';
import 'create_new_bookclub.dart';
import 'package:deer_bookclub_app/widgets/headers/go_back_header_tab.dart';
import 'package:deer_bookclub_app/widgets/Fields/custom_input_field.dart';

class BookclubSettingsPage extends StatefulWidget{
  const BookclubSettingsPage({
    super.key,
  });

  @override
  State<BookclubSettingsPage> createState() => _BookclubSettingsPage();
}

class _BookclubSettingsPage extends State<BookclubSettingsPage>{

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      body: Stack(
        children: [

          SafeArea(
            child: Column(
              children: [
                SizedBox(height: 53,),
                BookclubImagePicker(imageWidth: 130, editIconWidth: 30,),
                SizedBox(height: 40,),
                CustomCollapsible(
                  title: "Basic Info",
                  child: Column(
                    children: [
                      CustomInputField(label: "Bookclub Name",),
                      SizedBox(height: 20,),
                      CustomTextareaField(
                        label: "Bookclub Bio(optional)", 
                        maxLength: 60,
                        height: 100,
                      ),
                    ],
                  ),
                )
              ],
            ),
          ),
          // HEADER
          GoBackHeaderTab(
            pageName: "Bookclub Settings",
            goBackLabel: "Go Back",
            onPressed: () {
              Navigator.pop(context);
            },
          ),
        ],
      ),
    );
  }
}

class CustomCollapsible extends StatefulWidget{
  final String title;
  // final String type;
  final Widget child;
  
  const CustomCollapsible({
    super.key,
    required this.title,
    // required this.type,
    required this.child,
  });

  @override
  State<CustomCollapsible> createState() => _CollapsibleArrowState();
}

class _CollapsibleArrowState extends State<CustomCollapsible>{
  bool expanded = false;
  
  @override
  Widget build(BuildContext context) {
    return AnimatedContainer(
      duration: Duration(milliseconds: 300),
      child: Column(
        children: [
          // Top
          GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: (){
              setState(() {
                expanded = !expanded;

              });
            },
            child: Padding(
              padding: EdgeInsetsGeometry.only(right: 40, left: 40),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(widget.title,
                  style: GoogleFonts.breeSerif(
                    fontSize: 14,
                    color: Colors.black,
                  ),
                  ),
                  AnimatedRotation(
                    turns: expanded ? 0.5 : 0, 
                    duration: Duration(milliseconds: 250),
                    curve: Curves.easeOut,
                      child: SizedBox(
                        width: 12,
                        child: SvgPicture.asset('assets/svgs/arrow.svg',
                        fit: BoxFit.fill,
                        ),
                      ),
                    )
                ],
              ),
            ),
          ),

          // Body
          AnimatedSize(
            duration: Duration(milliseconds: 300),
            curve: Curves.easeOut,
            child: Padding(
              padding: EdgeInsets.only(top: 10, right: 20, left: 20),
              child: expanded
                ? widget.child
                : SizedBox(),
            ),
          ),
          Padding(
            padding: EdgeInsetsGeometry.only(right: 20, left: 20),
            child: Divider(color: Color(0xFFCCCCCC).withOpacity(0.5), thickness: 1,),
          )
        ],
      ),
    );
  }
}

