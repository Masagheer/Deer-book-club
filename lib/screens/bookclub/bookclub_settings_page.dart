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
            child: SingleChildScrollView(
              child: Column(
                children: [
                  SizedBox(height: 53,),
                  BookclubImagePicker(imageWidth: 130, editIconWidth: 30,),
                  SizedBox(height: 40,),
                  CollapsibleField(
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
                  CollapsibleField(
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
                  ListItem(
                    title: "Create Announcement",
                    onPressed: (){},
                  ),
                  ListItem(
                    title: "Create Book Poll",
                    onPressed: (){},
                  ),
                  ListItem(
                    title: "Manage Members",
                    onPressed: (){},
                  ),
                  ListItem(
                    title: "Invite Members via Link",
                    onPressed: (){},
                  ),
                  ListItem(
                    title: "Pending Requests",
                    type: "Notification",
                    onPressed: (){},
                  ),
                  ListItem(
                    title: "Add Previous Books",
                    type: "Plus",
                    onPressed: (){},
                  ),
                  ListItem(
                    title: "Upload Custom Stickers",
                    type: "Plus",
                    onPressed: (){},
                  ),
                  CollapsibleField(
                    title: "Advanced Settings",
                    type: "Arrow",
                    child: Column(
                      children: [
                        CheckBox(
                          title: "Have Only One Active Book at a time",
                          desc: "The bookclub must finish a book before moving to another one so you can’t have more than one being read at the same time.",
                          checked: true,
                          ),
                          CheckBox(
                          title: "Mark current book as DNF",
                          desc: "If not everyone has finished the book, mark it as finished to start reading the next book",
                          ),
                        SizedBox(height: 20,),
                        CustomTextareaField(
                          label: "Add Note(optional)", 
                          maxLength: 60,
                          height: 100,
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 35),
                  
                  Padding(
                    padding: EdgeInsets.only(right: 0, left: 0),
                    child: Text(
                      "Deleting the Bookclub will delete everything including \nthe books, book progress, the members and the\n discussions.",
                      textAlign: TextAlign.center,
                      style: GoogleFonts.figtree(
                        fontSize: 13,
                        color: Colors.black,
                      ),
                    ),
                  ),

                  const SizedBox(height: 22),

                  Text(
                    "Delete Bookclub",
                    style: GoogleFonts.figtree(
                      fontSize: 15,
                      color: Color(0xFFE74265),
                      fontWeight: FontWeight.bold,
                    ),
                  ),

                  const SizedBox(height: 100),
                ],
              ),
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

class CollapsibleField extends StatefulWidget{
  final String title;
  final String? type;
  final Widget child;
  
  const CollapsibleField({
    super.key,
    required this.title,
    this.type,
    required this.child,
  });

  @override
  State<CollapsibleField> createState() => _CollapsibleState();
}

class _CollapsibleState extends State<CollapsibleField>{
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
                    )
                    ,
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

class ListItem extends StatefulWidget{
  final String title;
  final String? type;
  final VoidCallback onPressed;
  
  const ListItem({
    super.key,
    required this.title,
    this.type,
    required this.onPressed,
  });

  @override
  State<ListItem> createState() => _ListItemState();
}

class _ListItemState extends State<ListItem>{
  bool expanded = false;
  int notificationCount = 2;
  
  @override
  Widget build(BuildContext context) {
    return AnimatedContainer(
      duration: Duration(milliseconds: 300),
      child: Column(
        children: [
          // Top
          GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: widget.onPressed,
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
                    if (widget.type == "Notification")
                      Container(
                        width: 30,
                        height: 30,
                        alignment: Alignment.center,

                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(999),
                          color: Color(0xFFF69FB0),
                        ),
                        child: Text("$notificationCount",
                        style: GoogleFonts.figtree(
                          color: Colors.white,
                        ),
                        ),
                      )
                    else if (widget.type == "Plus")
                      PlusCircle(size: 30)
                    else if (widget.type == "Empty")
                      SizedBox(),
                  ],
                ),
              ),
            )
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

class CheckBox extends StatefulWidget {
  final String title;
  final String desc;
  final bool? checked;

  const CheckBox({
    super.key,
    required this.title,
    required this.desc,  
    this.checked,
  });

  @override
  State<CheckBox> createState() => _CheckBoxState();
}

// checkbox
class _CheckBoxState extends State<CheckBox> {
  bool selected = false;

  @override
  void initState() {
    super.initState();

    widget.checked != null ? selected = true : selected = false;
  }

  void vote() {
    setState(() {
      selected = !selected;
    });
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: vote,

      child: AnimatedContainer(
        duration: const Duration(milliseconds: 280),
        curve: Curves.easeOut,

        margin: const EdgeInsets.only(bottom: 14),
        padding: const EdgeInsets.all(12),

        decoration: BoxDecoration(
          color: Colors.white,

          borderRadius: BorderRadius.circular(12),

          // border: Border.all(
          //   color: selected
          //       ? const Color(0xFFE74265).withOpacity(0.3)
          //       : Colors.black.withOpacity(0.06),
          // ),

          // boxShadow: selected
          //     ? [
          //         BoxShadow(
          //           color: const Color(0xFFE74265)
          //               .withOpacity(0.08),
          //           blurRadius: 18,
          //           spreadRadius: 1,
          //         ),
          //       ]
          //     : [],
        ),

        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [

            // INFO
            Expanded(
              child: Column(
                crossAxisAlignment:
                    CrossAxisAlignment.start,
                children: [

                  // TITLE + RADIO
                  Row(
                    mainAxisAlignment:
                        MainAxisAlignment.spaceBetween,

                    crossAxisAlignment:
                        CrossAxisAlignment.start,

                    children: [

                      Expanded(
                        child: Text(
                          widget.title,
                          style: GoogleFonts.figtree(
                            fontSize: 13,
                            color: Colors.black,
                          ),
                        ),
                      ),

                      AnimatedContainer(
                        duration:
                            const Duration(milliseconds: 220),

                        curve: Curves.easeOut,

                        width: 24,
                        height: 24,

                        decoration: BoxDecoration(
                          shape: BoxShape.circle,

                          border: Border.all(
                            color:
                                const Color(0xFFE74265),
                            width: 1.5,
                          ),

                          color: selected
                              ? const Color(0xFFE74265)
                              : Colors.transparent,
                        ),

                        child: AnimatedScale(
                          duration:
                              const Duration(milliseconds: 200),

                          scale: selected ? 1 : 0,

                          child: const Icon(
                            Icons.check,
                            size: 14,
                            color: Colors.white,
                          ),
                        ),
                      ),
                    ],
                  ),

                  const SizedBox(height: 6),

                  // DESCRIPTION
                  RichText(
                    text: TextSpan(
                      style: GoogleFonts.figtree(
                        fontSize: 11,
                        color: const Color(0xFF4B4B4B),
                        height: 1.4,
                      ),

                      children: [

                        TextSpan(
                          text:
                              widget.desc,
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}