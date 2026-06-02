import 'package:deer_bookclub_app/widgets/cards/book_thumbnail.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:deer_bookclub_app/widgets/headers/go_back_header_tab.dart';
import 'package:deer_bookclub_app/widgets/tiles/stat_item.dart';
import 'package:deer_bookclub_app/widgets/Fields/textarea_field.dart';
import 'package:deer_bookclub_app/widgets/cards/continue_reading_card.dart';
import 'package:deer_bookclub_app/widgets/buttons/collapsible.dart';
import 'package:deer_bookclub_app/widgets/Fields/custom_input_field.dart';
import 'package:deer_bookclub_app/widgets/Fields/checkbox.dart';
import 'package:deer_bookclub_app/widgets/headers/footer.dart';

class CurrentBookPage extends StatelessWidget{

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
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
                  SizedBox(height: 20,),
                  BookThumbnail(
                    bookTitle: "One Dark Window", 
                    bookAuthor: "Rachel Gillig", 
                    bookCoverURL: 'assets/bookcover.png',
                    bookSize: "large",
                  ),
                  SizedBox(height: 20,),

                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                    crossAxisAlignment: CrossAxisAlignment.center,
                    children: [
                      StatItem(
                        icon: "assets/svgs/chapter-icon.svg",
                        number: "12", 
                        label: "Chapters"
                      ),

                      StatItem(
                        icon: "assets/svgs/pages-icon.svg",
                        number: "400", 
                        label: "Pages"
                      ),

                      StatItem(
                        number: "1 Oct", 
                        label: "Started"
                      )
                    ],
                  ),
                  const SizedBox(height: 30),

                  // Book plot
                  Padding(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 18),

                    child: Text(
                      "Elspeth needs a monster. The monster might be her. Elspeth Spindle needs more than luck to stay safe in the eerie",
                      textAlign: TextAlign.center,
                      style: GoogleFonts.breeSerif(
                        fontSize: 12,
                        color: Colors.black,
                      ),
                    ),
                  ),

                  const SizedBox(height: 15),

                  Divider(
                    color: Colors.black.withOpacity(0.1),
                  ),

                  const SizedBox(height: 15),

                  CustomTextareaField(
                    label: "Note",
                    maxLength: 60,
                    height: 50,
                  ),

                  const SizedBox(height: 15),

                  // Your reading progress
                  ContinueReadingCard(
                    username: "Mehad",
                    avatarImage: "assets/pfp.png",
                    progress: 0.5,
                  ),

                  const SizedBox(height: 30),

                  for (int i = 0; i < 20; i++) ...[
                    const SizedBox(height: 10),
                    MemberReadingCard(
                      avatarImage: "assets/pfp.png",
                      username: "Mehad",
                      progress: 0.35,
                      badge: true,
                    ),
                    const SizedBox(height: 10),
                    Divider(
                      color: Colors.black.withOpacity(0.05),
                    ),
                  ],

                  Footer(
                    description: "Deleting the Bookclub will delete everything",
                    link: "DNF Book",
                    onTap: () {},
                    spacing: 0,
                  ),

                ],
              ),
            ),
          ),

          // Pinned chapters
          Padding(
            padding: EdgeInsetsGeometry.only(top: 70),
            child: Container(
              width: double.infinity,
              height: 40,
              decoration: BoxDecoration(
                color: Color(0xFFFDE5E6),
              ),
              child: Center(
                child: Text("Required Chapters:  15 to 27 ",
                style: GoogleFonts.breeSerif(
                  color: Colors.black
                ),
                ),
              ),
            ),
          ),
          
          // HEADER
          GoBackHeaderTab(
            pageName: "Current Book",
            goBackLabel: "Go Back",
            onPressed: () {
              Navigator.pop(context);
            },
            icon: 'assets/svgs/edit_pen.svg',
            onIconPressed: () {
              Navigator.push(context, 
              MaterialPageRoute(builder: (context) => CurrentBookSettingsPage())
              );
            },
          ),

        ],
      ),
    );
  }
}

class CurrentBookSettingsPage extends StatelessWidget{

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      body: Stack(
        children: [
          SafeArea(
            child: SingleChildScrollView(
              padding: const EdgeInsets.only(
                top: 60,
                left: 5,
                right: 5,
                bottom: 140,
              ),

              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  // SizedBox(height: 20,),
                  BookThumbnail(
                    bookTitle: "One Dark Window", 
                    bookAuthor: "Rachel Gillig", 
                    bookCoverURL: 'assets/bookcover.png',
                    bookSize: "normal",
                    isEditable: true,
                  ),

                  SizedBox(height: 20,),

                  CollapsibleField(
                    title: "Basic Info",
                    type: "Arrow",
                    child: Column(
                      children: [
                        SizedBox(height: 30,),
                        CustomInputField(label: "Book Name",),
                        SizedBox(height: 20,),
                        CustomTextareaField(
                          label: "Description", 
                          maxLength: 60,
                          height: 100,
                        ),
                        SizedBox(height: 30,),
                      ],
                    ),
                  ),

                  CollapsibleField(
                    title: "Required Chapters",
                    type: "Arrow",
                    child: Column(
                      children: [
                        SizedBox(height: 30,),
                        CustomInputField(label: "Start Chapter",),
                        SizedBox(height: 20,),
                        CustomInputField(label: "End Chapter",),
                        SizedBox(height: 30,),
                      ],
                    ),
                  ),

                  CollapsibleField(
                    title: "Advanced Settings",
                    type: "Arrow",
                    child: Column(
                      children: [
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
                        SizedBox(height: 40,),
                      ],
                    ),
                  ),

                  Footer(
                    description: "We’ve decided not to continue this book",
                    link: "DNF Book",
                    onTap: () {},
                  )
                ],
              ),
            ),
          ),
          
          // HEADER
          GoBackHeaderTab(
            pageName: "Current Book Settings",
            goBackLabel: "Cancel",
            onPressed: () {
              Navigator.pop(context);
            },
            // icon: 'assets/svgs/edit_pen.svg',
            // onIconPressed: () {
            //   Navigator.push(context, 
            //   MaterialPageRoute(builder: (context) => BookclubSettingsPage())
            //   );
            // },
          ),

        ],
      ),
    );
  }
}