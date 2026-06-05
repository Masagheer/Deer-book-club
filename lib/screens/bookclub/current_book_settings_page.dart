import 'package:flutter/material.dart';
import 'package:deer_bookclub_app/widgets/headers/go_back_header_tab.dart';
import 'package:deer_bookclub_app/widgets/headers/footer.dart';
import 'package:deer_bookclub_app/widgets/Fields/textarea_field.dart';
import 'package:deer_bookclub_app/widgets/Fields/custom_input_field.dart';
import 'package:deer_bookclub_app/widgets/Fields/checkbox.dart';
import 'package:deer_bookclub_app/widgets/cards/book_thumbnail.dart';
import 'package:deer_bookclub_app/widgets/buttons/collapsible.dart';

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
                        RequiredChapters(),
                        SizedBox(height: 20,),
                        // CustomInputField(label: "Start Chapter",),
                        // SizedBox(height: 20,),
                        // CustomInputField(label: "End Chapter",),
                        // SizedBox(height: 30,),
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

class RequiredChapters extends StatefulWidget{

  const RequiredChapters({
    super.key,
  });

  @override
  State<RequiredChapters> createState() => RequiredChaptersState();
}

enum ReadingType {
  chapters,
  page,
}

class RequiredChaptersState extends State<RequiredChapters>{
  ReadingType selectedType = ReadingType.chapters;
  
  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Row(
          children: [
            CorrectRatioButton(
              selected: selectedType == ReadingType.chapters,
              size: 20,
              onTap: () {
                setState(() {
                  selectedType = ReadingType.chapters;
                });
              },
            ),

            const SizedBox(width: 10),

            const Text("Chapters"),

            const SizedBox(width: 40),

            CorrectRatioButton(
              selected: selectedType == ReadingType.page,
              size: 20,
              onTap: () {
                setState(() {
                  selectedType = ReadingType.page;
                });
              },
            ),

            const SizedBox(width: 10),

            const Text("Page Numbers"),
          ],
        )
      ],
    );
  }
}

class CorrectRatioButton extends StatelessWidget{
  final VoidCallback onTap;
  final bool selected; 
  final double? size;

  const CorrectRatioButton({
    super.key,
    required this.onTap,
    required this.selected,
    this.size,
  });

  double radioSize(){
    if (size != null){
      return size!;
    }else{
      return 25.0;
    }
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: SizedBox(
        width: radioSize(),
        height: radioSize(),

        child: Stack(
          alignment: Alignment.center,
          children: [
            // bottom pink circle
            Container(
              width: radioSize(),
              height: radioSize(),

              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: Color(0xFFE74265),
              ),
            ),

            // white animated top circle
            AnimatedScale(
              scale: selected ? 0.7 : 1, 
              duration: Duration(milliseconds: 220),
              curve: Curves.easeOutBack,
              child: Container(
                width: radioSize() - 2.0,
                height: radioSize() - 2.0,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: Colors.white,
                ),
              ),
            )
          ],
        ),
      ),
    );
  }
}

class CustomRadio extends StatelessWidget {
  final bool selected;
  final VoidCallback onTap;

  const CustomRadio({
    super.key,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,

      child: SizedBox(
        width: 34,
        height: 34,

        child: Stack(
          alignment: Alignment.center,
          children: [

            // OUTER RING
            Container(
              width: 34,
              height: 34,

              decoration: BoxDecoration(
                shape: BoxShape.circle,
                border: Border.all(
                  color: const Color(0xFFE74265),
                  width: 2.3,
                ),
              ),
            ),

            // INNER DOT
            AnimatedScale(
              scale: selected ? 1 : 0,
              duration: const Duration(milliseconds: 220),
              curve: Curves.easeOutBack,

              child: Container(
                width: 34,
                height: 34,

                decoration: const BoxDecoration(
                  color: Color(0xFFE74265),
                  shape: BoxShape.circle,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}