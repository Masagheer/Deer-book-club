import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:google_fonts/google_fonts.dart';

class BookThumbnail extends StatelessWidget {
  final String bookTitle;
  final String bookAuthor;
  final String bookCoverURL;
  final String? bookSize;
  final double? progress;
  final String? starRating;
  final bool? isEditable;

  BookThumbnail({
    super.key,
    required this.bookTitle,
    required this.bookAuthor,
    required this.bookCoverURL,
    this.bookSize,
    this.progress,
    this.starRating,
    this.isEditable,
  });

  final List<Map<String, double>> bookSizes = [
    // small
    {
      "width": 98,
      "height": 152,
    },
    // Normal 
    {
      "width": 132,
      "height": 205,
    },
    //large
    {
      "width": 149,
      "height": 232,
    },
    // X-large
    {
      "width": 214,
      "height": 333,
    },
  ];

  double getWidth() {
    if (bookSize == "small"){
      return bookSizes[0]["width"]!;
    }else if (bookSize == "normal"){
      return bookSizes[1]["width"]!;
    }else if (bookSize == "large"){
      return bookSizes[2]["width"]!;
    }else if (bookSize == "x-large"){
      return bookSizes[3]["width"]!;
    }else{
      return bookSizes[1]["width"]!;
    }
  }

  double getHeight() {
    if (bookSize == "small"){
      return bookSizes[0]["height"]!;
    }else if (bookSize == "normal"){
      return bookSizes[1]["height"]!;
    }else if (bookSize == "large"){
      return bookSizes[2]["height"]!;
    }else if (bookSize == "x-large"){
      return bookSizes[3]["height"]!;
    }else{
      return bookSizes[1]["height"]!;
    }
  }

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      // width: 130,
      width: getWidth(),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [

          /// BOOK COVER + PROGRESS BAR
          Stack(
            children: [

              /// BOOK COVER
              Container(
                width: getWidth(),
                height: getHeight(),
                clipBehavior: Clip.hardEdge,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Image.asset(
                  bookCoverURL,
                  fit: BoxFit.cover,
                ),
              ),

              /// PROGRESS BAR
              progress != null
              ? Positioned(
                left: 12,
                right: 12,
                bottom: 12,
                child: Stack(
                  children: [

                    /// GREY BACKGROUND
                    Container(
                      height: 5,
                      decoration: BoxDecoration(
                        color: Colors.white.withOpacity(0.35),
                        borderRadius: BorderRadius.circular(20),
                      ),
                    ),

                    /// WHITE PROGRESS
                    FractionallySizedBox(
                      widthFactor: progress!,
                      child: Container(
                        height: 5,
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(20),
                        ),
                      ),
                    ),
                  ],
                ),
              )
              : SizedBox()
              ,

              // edit btn
              isEditable != null && isEditable == true
              ? Positioned(
                top: 5,
                right: 5,
                child: Container(
                  width: 30,
                  height: 30,
                  decoration: BoxDecoration(
                    color: Colors.white,
                    shape: BoxShape.circle,
                  ),
                  child: Center(
                    child: SvgPicture.asset('assets/svgs/edit.svg',
                    width: 15,
                    height: 15,
                    ),
                  ),
                )
              )
              : SizedBox()
              ,

              // StarRating
              starRating != null
              ? Positioned(
                top: 5,
                right: 5,
                child: Row(
                  children: [
                    SvgPicture.asset('assets/svgs/star.svg',
                    width: 10,
                    height: 10,
                    ),
                    SizedBox(width: 5),
                    Text(starRating as String,
                    style: GoogleFonts.breeSerif(
                      fontSize: 13,
                      color: Colors.white
                    ),
                    )
                  ],
                )
              )
              : SizedBox(),
            ],
          ),

          const SizedBox(height: 8),

          SizedBox(
            width: getWidth(),
            child: Column(
              children: [
                Text(
                  bookTitle,
                  maxLines: 1,
                  softWrap: false,
                  overflow: TextOverflow.ellipsis,
                  textAlign: TextAlign.center,
                  style: GoogleFonts.breeSerif(
                    fontSize: 13,
                    color: Colors.black,
                  ),
                ),

                const SizedBox(height: 2),

                Text(
                  bookAuthor,
                  maxLines: 1,
                  softWrap: false,
                  overflow: TextOverflow.ellipsis,
                  textAlign: TextAlign.center,
                  style: GoogleFonts.figtree(
                    fontSize: 11,
                    color: const Color(0xFFA2A2A2),
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}