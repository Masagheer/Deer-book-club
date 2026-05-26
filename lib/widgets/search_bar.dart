import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:google_fonts/google_fonts.dart';

// Searchbar widget
class CustomSearchBar extends StatelessWidget{
  final String placeholder;
  final bool filter;

  const CustomSearchBar({
    super.key,
    required this.placeholder,
    required this.filter,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 48,
      padding: const EdgeInsets.symmetric(horizontal: 16),
      decoration: BoxDecoration(
        color: const Color(0xFFECF0F3).withOpacity(0.5),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(
          color: Colors.black.withOpacity(0.1),
          width: 1.2,
        ),
      ),
      child: Row(
        children: [
          SvgPicture.asset(
            'assets/svgs/search.svg',
            width: 18,
          ),

          const SizedBox(width: 12),

          Expanded(
            child: TextField(
              decoration: InputDecoration(
                hintText: placeholder,
                hintStyle: GoogleFonts.figtree(
                  fontSize: 14,
                  color: const Color(0xFFA2A2A2),
                ),
                border: InputBorder.none,
              ),
            ),
          ),

          filter ?
          Image.asset(
            'assets/filter.png',
            width: 18,
          )
          :
          SizedBox()
          ,
        ],
      ),
    );
  }
}