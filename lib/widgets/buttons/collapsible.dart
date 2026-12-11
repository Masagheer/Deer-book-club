import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:flutter_svg/flutter_svg.dart';

class CollapsibleField extends StatefulWidget{
  final String title;
  final String? type;
  final Widget child;
  final bool? toggleState;
  // add a callback to check for changes for the toggle button
  final ValueChanged<bool>? onToggleChanged;
  
  const CollapsibleField({
    super.key,
    required this.title,
    this.type,
    required this.child,
    this.toggleState,
    this.onToggleChanged,
  });

  @override
  State<CollapsibleField> createState() => _CollapsibleState();
}

class _CollapsibleState extends State<CollapsibleField>{
  bool expanded = false;

  @override
  void initState(){
    super.initState();

    if (widget.type == "Toggle"){
      expanded = widget.toggleState ?? false;
    }
  }

  @override
  void didUpdateWidget(covariant CollapsibleField oldWidget) {
    super.didUpdateWidget(oldWidget);

    if (widget.toggleState != oldWidget.toggleState) {
      setState(() {
        expanded = widget.toggleState ?? false;
      });
    }
  }

  void _setExpanded(bool value) {
    setState(() => expanded = value);
    if (widget.type == "Toggle") {
      widget.onToggleChanged?.call(value);
    }
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedContainer(
      duration: Duration(milliseconds: 300),
      child: Column(
        children: [
          // Top
          GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: () => _setExpanded(!expanded),
            // onTap: (){
            //   setState(() {
            //     expanded = !expanded;
            //   });
            // },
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
                          onChanged: _setExpanded,
                          activeColor: Colors.white,
                          activeTrackColor: const Color(0xFFE74265),
                          inactiveThumbColor: Colors.white,
                          inactiveTrackColor: Colors.grey.shade300,
                        ),
                        // child: Switch(
                        //   value: expanded,
                        //   onChanged: (value) {
                        //     setState(() {
                        //       expanded = value;
                        //     });
                        //     // onChange, call onToggleChanged
                        //     widget.onToggleChanged?.call(value);
                        //   },
                        //   activeColor: Colors.white,
                        //   activeTrackColor: const Color(0xFFE74265),
                        //   inactiveThumbColor: Colors.white,
                        //   inactiveTrackColor: Colors.grey.shade300,
                        // ),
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