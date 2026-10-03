import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:deer_bookclub_app/widgets/buttons/plus_button.dart';

class SettingsListItem extends StatefulWidget{
  final String title;
  final String? type;
  final int? count;
  final VoidCallback onPressed;
  
  const SettingsListItem({
    super.key,
    required this.title,
    this.type,
    this.count,
    required this.onPressed,
  });

  @override
  State<SettingsListItem> createState() => _SettingsListItemState();
}

class _SettingsListItemState extends State<SettingsListItem>{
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
                    if (widget.type == "Notification" &&
                      (widget.count ?? notificationCount) > 0)
                    Container(
                      width: 30,
                      height: 30,
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(999),
                        color: Color(0xFFF69FB0),
                      ),
                      child: Text(
                        "${widget.count ?? notificationCount}",
                        style: GoogleFonts.figtree(color: Colors.white),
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