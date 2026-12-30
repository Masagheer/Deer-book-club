import 'package:deer_bookclub_app/widgets/cards/book_thumbnail.dart';
import 'package:flutter/material.dart';
import 'package:flutter_rating_bar/flutter_rating_bar.dart';
import 'package:deer_bookclub_app/widgets/headers/go_back_header_tab.dart';
import 'package:deer_bookclub_app/widgets/cards/members_reading_card.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:deer_bookclub_app/widgets/theme/app_colors.dart';

class PastBooksPage extends StatelessWidget{

  // Past books list
  List<Map<String, String>> pastBooks = [
    {
      "bookTitle": "House of Hollow",
      "bookAuthor": "Rachel Gillig",
      "bookCoverURL": "assets/bookcover4.png",
      "starRating": "4.3",
    },
    {
      "bookTitle": "The Likeness",
      "bookAuthor": "Tana French",
      "bookCoverURL": "assets/bookcover5.png",
      "starRating": "4.3",
    },
  ];

  // BookThumbnail(
  //   bookTitle: "House Of Hollow",
  //   bookAuthor: "Rachel Gillig",
  //   bookCoverURL: "assets/bookcover4.png",
  //   starRating: "4.3",
  //   bookSize: "small",
  // )

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: context.colors.page,
      body: Stack(
        children: [
          SafeArea(
            child: SingleChildScrollView(
              child: Padding(
                padding: EdgeInsetsGeometry.only(top: 75, right: 30, left: 30),
                child: GridView.builder(
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    itemCount: pastBooks.length,

                    gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                      crossAxisCount: 3,
                      crossAxisSpacing: 12,
                      mainAxisSpacing: 20,
                      mainAxisExtent: 230,
                    ), 

                    itemBuilder: (context, index){
                      return BookThumbnail(
                        bookPath: "",
                        bookTitle: pastBooks[index]["bookTitle"]!, 
                        bookAuthor: pastBooks[index]["bookAuthor"]!, 
                        bookCoverURL: pastBooks[index]["bookCoverURL"]!,
                        starRating: pastBooks[index]["starRating"],
                        bookSize: "small",
                        onClick: (){
                          Navigator.push(context, 
                            MaterialPageRoute(builder: (context) => 
                              PastBookDetailsPage()));
                        },
                      );
                    }
                ),
              ),
            )
          ),
          // header
          GoBackHeaderTab(
            pageName: "Past Books",
            goBackLabel: "Go Back",
            onPressed: () {
              Navigator.pop(context);
            },
            icon: 'assets/svgs/plus_sign.svg',
            onIconPressed: (){
              
            },
          ),
        ],
      ),
    );
  }
}

class PastBookDetailsPage extends StatefulWidget{
  const PastBookDetailsPage({
    super.key
  });

  @override
  State<PastBookDetailsPage> createState() => PastBookDetailsState();
}

class PastBookDetailsState extends State<PastBookDetailsPage>{

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: context.colors.page,
      body: Stack(
        children: [
          SafeArea(
            child: SingleChildScrollView(
              padding: const EdgeInsets.only(
                top: 70,
                left: 24,
                right: 24,
                bottom: 140,
              ),

              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  // SizedBox(height: 20,),
                  BookThumbnail(
                    bookPath: "",
                    bookTitle: "One Dark Window", 
                    bookAuthor: "Rachel Gillig", 
                    bookCoverURL: 'assets/bookcover.png',
                    bookSize: "large",
                    onClick: () {
                      
                    },
                  ),
                  const SizedBox(height: 30),

                  Text("Congratulations! You have finished your book",
                  style: GoogleFonts.figtree(
                    fontSize: 12,
                    color: context.colors.text
                  ),
                  ),

                  const SizedBox(height: 20),

                  Text("Add a rating:",
                  style: GoogleFonts.figtree(
                    fontSize: 12,
                    color: context.colors.text
                  ),
                  ),

                  const SizedBox(height: 10),
                  
                  RatingBar.builder(
                    initialRating: 0,
                    minRating: 1,
                    allowHalfRating: false,
                    itemCount: 5,
                    itemBuilder: (context, _) => Icon(
                      Icons.star,
                      color: context.colors.accent,
                    ),
                    onRatingUpdate: (rating) {
                      print(rating);
                    },
                  ),

                  const SizedBox(height: 50),

                  for (int i = 0; i < 10; i++) ...[
                    const SizedBox(height: 10),
                    MemberReadingCard(
                      avatarImage: "assets/pfp.png",
                      username: "Mehad",
                      badge: true,
                      stars: 2,
                    ),
                    const SizedBox(height: 10),
                    Divider(
                      color: context.colors.text.withOpacity(0.05),
                    ),
                  ],

                ],
              ),
            ),
          ),
          // HEADER
          GoBackHeaderTab(
            pageName: "Rate Book",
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