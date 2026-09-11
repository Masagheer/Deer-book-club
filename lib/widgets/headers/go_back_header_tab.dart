import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:google_fonts/google_fonts.dart';
import '../buttons/go_back_button.dart';

class GoBackHeaderTab extends StatelessWidget{
  final String pageName;
  final String goBackLabel;
  final VoidCallback onPressed;
  final String? icon;
  final VoidCallback? onIconPressed;
  final double? iconOpacity;

  const GoBackHeaderTab({
    super.key,
    required this.pageName,
    required this.goBackLabel,
    required this.onPressed,
    this.icon,
    this.onIconPressed,
    this.iconOpacity,
  });

  @override
  Widget build(BuildContext context) {
    return Positioned(
      top: 0,
      left: 0,
      right: 0,
      child: ClipRRect(
        child: BackdropFilter(
          filter: ImageFilter.blur(
            sigmaX: 20,
            sigmaY: 20,
          ),
          child: Container(
            child: Padding(
              padding: EdgeInsets.only(left: 30, right: 30, top: 40, bottom: 10,),
              child: Row(
                children: [

                  // LEFT
                  Expanded(
                    child: Align(
                      alignment: Alignment.centerLeft,
                      child: GoBackButton(
                        label: goBackLabel,
                        onPressed: onPressed,
                      ),
                    ),
                  ),

                  // CENTER TITLE
                  Text(
                    pageName,
                    style: GoogleFonts.figtree(
                      color: Colors.black,
                      fontSize: 15,
                      fontWeight: FontWeight.bold,
                    ),
                  ),

                  // RIGHT ICON
                  Expanded(
                    child: Align(
                      alignment: Alignment.centerRight,
                      child: icon != null
                          ? GestureDetector(
                              onTap: onIconPressed,
                              behavior: HitTestBehavior.opaque,
                              child: 
                              Padding( 
                                padding: EdgeInsets.only(left: 4, top: 12, bottom: 12, right: 4), 
                                child: Opacity( 
                                  opacity: iconOpacity ?? 1.0,
                                  child: SvgPicture.asset(
                                    icon!,
                                    width: 20,
                                  ),
                                ),
                              ),
                            )
                          : const SizedBox(),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}