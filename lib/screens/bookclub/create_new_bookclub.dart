import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:image_picker/image_picker.dart';
import 'bookclubs_page.dart';
import 'package:deer_bookclub_app/widgets/Fields/textarea_field.dart';
import 'package:deer_bookclub_app/widgets/Fields/custom_input_field.dart';
import 'package:deer_bookclub_app/widgets/buttons/gradient_button.dart';
import 'package:deer_bookclub_app/widgets/popups/bottom_sheet_popup.dart';
import 'package:deer_bookclub_app/widgets/headers/go_back_header_tab.dart';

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
                  BookclubImagePicker(imageWidth: 210,),
                  SizedBox(height: 30,),
                  CustomInputField(label: "Bookclub Name"),
                  SizedBox(height: 20,),
                  CustomTextareaField(label: "Bookclub Bio(optional)", controller: TextEditingController(),),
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
  final double imageWidth; 
  final double? editIconWidth;

  const BookclubImagePicker({
    super.key,
    required this.imageWidth,
    this.editIconWidth,
  });

  @override
  State<BookclubImagePicker> createState() =>
      _BookclubImagePickerState();
}

class _BookclubImagePickerState extends State<BookclubImagePicker> {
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
          GestureDetector(
            onTap: pickImage,
            child: Container(
              width: widget.imageWidth,
              height: widget.imageWidth,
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
            )
          ),

          // Edit Button
          Positioned(
            bottom: widget.imageWidth / 26.25,
            right: 8,
            child: GestureDetector(
              onTap: pickImage,

              child: Container(
                width:
                  widget.editIconWidth != null
                  ? widget.editIconWidth
                  : widget.imageWidth / 4.375,
                height: widget.editIconWidth != null
                  ? widget.editIconWidth
                  : widget.imageWidth / 4.375,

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
                    width: widget.editIconWidth != null
                    ? ((widget.editIconWidth!) - 10.0)
                    : widget.imageWidth / 8.5,
                    height: widget.editIconWidth != null
                    ? ((widget.editIconWidth!) - 10.0)
                    : widget.imageWidth / 8.5,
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