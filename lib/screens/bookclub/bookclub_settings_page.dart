import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:google_fonts/google_fonts.dart';
import 'create_new_bookclub.dart';
import 'package:deer_bookclub_app/widgets/Fields/textarea_field.dart';
import 'package:deer_bookclub_app/widgets/headers/go_back_header_tab.dart';
import 'package:deer_bookclub_app/widgets/Fields/custom_input_field.dart';
import 'package:deer_bookclub_app/widgets/buttons/plus_button.dart';

class BookclubSettingsPage extends StatefulWidget{
  const BookclubSettingsPage({
    super.key,
  });

  @override
  State<BookclubSettingsPage> createState() => _BookclubSettingsPage();
}

class _BookclubSettingsPage extends State<BookclubSettingsPage>{
  int ruleCount = 1;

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
                CollapsibleArrow(
                  title: "Basic Info",
                  type: "Arrow",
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
                ),
                CollapsibleArrow(
                  title: "Bookclub Rules",
                  type: "Toggle",
                  child: Column(
                    children: [
                      SizedBox(height: 10,),
                      Column(
                        children: [
                          for (int i = 0; i <= ruleCount; i++)
                            Column(
                              children: [
                                SizedBox(height: 10,),
                                PlainInputField(
                                  placeholder: "Rule",
                                  onClose: () {
                                    setState(() {
                                      ruleCount--;
                                    });
                                  },
                                ),
                              ],
                            ),
                        ],
                      ),
                      SizedBox(height: 20,),
                      GestureDetector(
                        onTap: (){
                          setState(() {
                            ruleCount++;
                          });
                        },
                        child: PlusCircle(size: 30,),
                      ),
                      SizedBox(height: 20,),
                    ],
                  ),
                ),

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

class CollapsibleArrow extends StatefulWidget{
  final String title;
  final String type;
  final Widget child;
  
  const CollapsibleArrow({
    super.key,
    required this.title,
    required this.type,
    required this.child,
  });

  @override
  State<CollapsibleArrow> createState() => _CollapsibleArrowState();
}

class _CollapsibleArrowState extends State<CollapsibleArrow>{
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
            child: SizedBox(
              height: 40,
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
                    if (widget.type == "Arrow")
                    // SVG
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
                    else if (widget.type == "Toggle")
                      Transform.scale(
                        scale: 0.8,
                        child: Switch(
                        value: expanded,
                        onChanged: (value) {
                          setState(() {
                            expanded = !expanded;
                          });
                        },
                        activeColor: Colors.white,
                        activeTrackColor: const Color(0xFFE74265),
                        inactiveThumbColor: Colors.white,
                        inactiveTrackColor: Colors.grey.shade300,
                      ),
                    ),
                  ],
                ),
              ),
            )
          ),

          // Body
          AnimatedSize(
            duration: Duration(milliseconds: 300),
            curve: Curves.easeOut,
            child: Padding(
              padding: EdgeInsets.only(top: 0, right: 40, left: 40),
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

