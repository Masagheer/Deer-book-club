import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:image_picker/image_picker.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:deer_bookclub_app/widgets/search_bar.dart';
import 'package:deer_bookclub_app/widgets/empty_state.dart';
import 'package:deer_bookclub_app/widgets/curved_navbar.dart';
import 'package:deer_bookclub_app/widgets/main_header_tab.dart';
import 'package:deer_bookclub_app/widgets/custom_input_field.dart';
import 'package:deer_bookclub_app/widgets/gradient_button.dart';
import 'package:deer_bookclub_app/widgets/bottom_sheet_popup.dart';

class BookclubPage extends StatefulWidget {
  final int? bookclubsCount;

  const BookclubPage({super.key, this.bookclubsCount});

  @override
  State<BookclubPage> createState() => _BookclubPageState();
}

class _BookclubPageState extends State<BookclubPage>{
  // HOME is active
  int selectedIndex = 1;
  bool isMenuOpen = false;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      resizeToAvoidBottomInset: false,
      backgroundColor: Colors.white,
      body: Stack(
        children: [
          // Main scrollable content
          SafeArea(
            child: SingleChildScrollView(
              child: Padding(
                padding: EdgeInsets.symmetric(horizontal: 24),
                child: Column(
                  children: [
                    SizedBox(height: 69,),

                    // Search bar
                    CustomSearchBar(
                      placeholder: "Search for Bookclubs", 
                      filter: false,
                    ),

                    widget.bookclubsCount == 0 
                    ? bookclubpageEmptyState()
                    : BookclubsListing()
                    ,
                  ],
                ),
              ),
            )
          ),

          // Navbar start
          CurvedNavbar(
            selectedIndex: selectedIndex, 
            onChanged: (index) {
              setState(() {
                selectedIndex = index;
              });
            }
          ),

          // Header
          MainHeaderTab(pageName: "Bookclubs",)
        ],
      ),
    );
  }
}

class bookclubpageEmptyState extends StatelessWidget{
  const bookclubpageEmptyState({
    super.key
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        SizedBox(height: 75),
        EmptyState(
          message: "You don’t have any\n bookclubs yet", 
          imageURL: 'assets/empty_states/No_books_empty_crop.png'
        ),
        SizedBox(height: 75),
        PlusButton(
          label: "Create a new bookclub", 
          onTap: (){
            Navigator.push(
              context, MaterialPageRoute(
                builder: (context) => CreateNewBookclubPage()));
          } 
        ),
      ],
    );
  }
}

// Add Button
class PlusButton extends StatelessWidget {
  final String label;
  final VoidCallback onTap;

  const PlusButton({
    super.key,
    required this.label,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,

      child: Container(
        height: 68,
        padding: const EdgeInsets.symmetric(horizontal: 22),

        decoration: BoxDecoration(
          color: Colors.white,

          borderRadius: BorderRadius.circular(10),

          border: Border.all(
            color: Colors.black.withOpacity(0.08),
            width: 1.2,
          ),
        ),

        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [

            /// Empty space to keep title centered
            const SizedBox(width: 42),

            Text(
              "Create a new bookclub",
              style: GoogleFonts.breeSerif(
                fontSize: 15,
                color: Colors.black,
              ),
            ),

            const SizedBox(width: 18),

            /// Pink Plus Button
            Container(
              width: 25,
              height: 25,

              decoration: BoxDecoration(
                color: const Color(0xFFE74265),
                shape: BoxShape.circle,

                boxShadow: [
                  BoxShadow(
                    color: const Color(0xFFE74265).withOpacity(0.35),
                    blurRadius: 12,
                    offset: const Offset(0, 4),
                  ),
                ],
              ),

              child: Center(
                child: SvgPicture.asset(
                  'assets/svgs/plus.svg',
                  width: 10,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class BookclubsListing extends StatelessWidget{

  @override
  Widget build(BuildContext context) {
    // TODO: List bookclubs
    throw UnimplementedError();
  }
}

// create new bookclub page
class CreateNewBookclubPage extends StatefulWidget {
  const CreateNewBookclubPage({super.key});

  @override
  State<CreateNewBookclubPage> createState() => _CreateNewBookclubState();
}

class _CreateNewBookclubState extends State<CreateNewBookclubPage> {

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      body: Stack(
        children: [
          SafeArea(
            child: Padding(padding: EdgeInsets.symmetric(horizontal: 20),
              child: Column(
                mainAxisAlignment: .start,
                crossAxisAlignment: .start,
                children: [
                  SizedBox(height: 13,),
                  SizedBox(height: 40,),
                  

                  // Form
                  BookclubImagePicker(),
                  SizedBox(height: 30,),
                  CustomInputField(label: "Bookclub Name"),
                  SizedBox(height: 20,),
                  CustomTextareaField(label: "Bookclub Bio(optional)"),
                  SizedBox(height: 20,),

                  // CTA Button
                  GradientButton(
                      label: "Create Bookclub",
                      onPressed: () {
                        SuccessBottomSheetPopup(
                          context, 
                          title: "Successful!", 
                          paragraph: "Your Bookclub was created\n successfully",
                          buttonText: "Done",
                          onPressed: () => {
                            Navigator.push(
                              context, MaterialPageRoute(
                                builder: (context) => 
                                const BookclubPage()
                              )
                            ),
                          },
                        );
                      },
                    )
                ],
              ),
            ),
          ),
          GoBackHeaderTab(
            pageName: "Create Bookclub",
            goBackLabel: "Cancel",
            onPressed: () {
              Navigator.push(context, 
              MaterialPageRoute(builder: (context) => const BookclubPage()));
            },
          ),
        ],
      ),
    );
  }
}

class BookclubImagePicker extends StatefulWidget {
  const BookclubImagePicker({super.key});

  @override
  State<BookclubImagePicker> createState() =>
      _BookclubImagePickerState();
}

class _BookclubImagePickerState
    extends State<BookclubImagePicker> {

  File? selectedImage;

  Future<void> pickImage() async {

    final pickedFile =
        await ImagePicker().pickImage(
      source: ImageSource.gallery,
      imageQuality: 85,
    );

    if (pickedFile != null) {
      setState(() {
        selectedImage = File(pickedFile.path);
      });
    }
  }

  @override
  Widget build(BuildContext context) {

    return Center(
      child: Stack(
        clipBehavior: Clip.none,
        children: [

          // Main Circle
          Container(
            width: 210,
            height: 210,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: const Color(0xFFF7D7DE),
              image: selectedImage != null
                  ? DecorationImage(
                      image: FileImage(selectedImage!),
                      fit: BoxFit.cover,
                    )
                  : null,
            ),

            child: selectedImage == null
                ? ClipOval(
                    child: Image.asset(
                      'assets/default_bookclub.png',
                      fit: BoxFit.cover,
                    ),
                  )
                : null,
          ),

          // Edit Button
          Positioned(
            bottom: 8,
            right: 8,
            child: GestureDetector(
              onTap: pickImage,

              child: Container(
                width: 48,
                height: 48,

                decoration: BoxDecoration(
                  color: Colors.white,
                  shape: BoxShape.circle,

                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withOpacity(0.08),
                      blurRadius: 12,
                      offset: const Offset(0, 4),
                    ),
                  ],
                ),

                child: Center(
                  child: SvgPicture.asset(
                    'assets/svgs/edit.svg',
                    width: 20,
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}