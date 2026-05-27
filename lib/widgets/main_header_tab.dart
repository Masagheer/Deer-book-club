import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:google_fonts/google_fonts.dart';
import 'go_back_button.dart';

class MainHeaderTab extends StatelessWidget{
  final String pageName;

  const MainHeaderTab({
    super.key,
    required this.pageName,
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
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Container(
                      width: 40,
                      decoration: BoxDecoration(
                        boxShadow: [
                          BoxShadow(
                            color: Color(0xfFE54368).withOpacity(0.1),
                            blurRadius: 20,
                            spreadRadius: 0,
                            offset: const Offset(0, 4),
                          ),
                        ],
                      ),
                      child: SvgPicture.asset(
                        'assets/svgs/Bell.svg',
                        width: 24,
                      ),
                    ),
                    Text(pageName,
                    style: GoogleFonts.figtree(
                      color: Colors.black,
                      fontSize: 17,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  Container(
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,

                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withOpacity(0.1),
                          blurRadius: 10.8,
                          spreadRadius: 0,
                          offset: const Offset(0, 4),
                        )
                      ]
                    ),
                    child: ClipRRect(
                      borderRadius: BorderRadiusGeometry.circular(999),
                      child: Image.asset('assets/pfp.png',
                        width: 43,
                        height: 43,
                        fit: BoxFit.cover,
                      ) 
                    )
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

class GoBackHeaderTab extends StatelessWidget{
  final String pageName;
  final String goBackLabel;
  final VoidCallback onPressed;

  const GoBackHeaderTab({
    super.key,
    required this.pageName,
    required this.goBackLabel,
    required this.onPressed,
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
                  mainAxisAlignment: MainAxisAlignment.start,
                  children: [
                    GoBackButton(
                      label: goBackLabel,
                      onPressed: onPressed,
                    ),
                    SizedBox(width: 30,),
                    Text(pageName,
                    style: GoogleFonts.figtree(
                      color: Colors.black,
                      fontSize: 17,
                      fontWeight: FontWeight.bold,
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