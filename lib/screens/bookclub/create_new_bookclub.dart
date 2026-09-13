import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:image_picker/image_picker.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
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
  final bookclubNameController = TextEditingController();
  final bookclubBioController = TextEditingController();

  File? selectedImage;

  String? bookclubName;
  String? bookclubBio;

  Future<void> createBookclub() async { 
    final user = Supabase.instance.client.auth.currentUser; 
    if (user == null) { 
      throw Exception('You must be logged in to create a bookclub.'); 
    } 
    
    final name = bookclubNameController.text.trim(); 
    final bio = bookclubBioController.text.trim(); 
    
    if (name.isEmpty) { 
      ScaffoldMessenger.of(context).showSnackBar( 
        const SnackBar( 
          content: Text('Please enter a bookclub name.'), 
          ), 
        ); 
        
        return; 
      } 

      try { 
        await Supabase.instance.client.from('bookclubs').insert({
           'name': name, 
           'bio': bio.isEmpty ? null : bio, 
           'image_url': null, 
           'owner_id': user.id, 
          }); 
        if (!mounted) return; 
        SuccessBottomSheetPopup( context, 
        title: "Successful!", 
        paragraph: "Your Bookclub was created\nsuccessfully", 
        buttonText: "Done", 
        onPressed: () { 
          Navigator.pushReplacement( context, 
            MaterialPageRoute( builder: (context) => 
            const BookclubPage(), 
            ), 
          ); 
        }, 
      ); 
      } on PostgrestException catch (e) { 
        if (!mounted) return; 
        ScaffoldMessenger.of(context).showSnackBar( 
          SnackBar( content: Text(e.message), 
          ), 
        ); 
      } catch (e) { 
        if (!mounted) return; 
        ScaffoldMessenger.of(context).showSnackBar( 
          SnackBar( content: Text('Something went wrong: $e'), ), 
        ); 
      } 
    } 
    
    
    @override void dispose() { 
      bookclubNameController.dispose(); 
      bookclubBioController.dispose(); 
      super.dispose(); 
    }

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
                  BookclubImagePicker(
                    imageWidth: 160,

                    // Give the selected image back to the page
                    onImageSelected: (image){
                      setState(() {
                        selectedImage = image;
                      });
                    }
                    ),
                  SizedBox(height: 30,),
                  CustomInputField(textController: bookclubNameController, label: "Bookclub Name"),
                  SizedBox(height: 20,),
                  CustomTextareaField(controller: bookclubBioController, label: "Bookclub Bio(optional)"),
                  SizedBox(height: 20,),

                  // CTA Button
                  GradientButton(
                      label: "Create Bookclub",
                      onPressed: () {
                        createBookclub();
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
  final ValueChanged<File?>? onImageSelected;

  const BookclubImagePicker({
    super.key,
    required this.imageWidth,
    this.editIconWidth,
    this.onImageSelected,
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
      final image = File(pickedFile.path);
      setState(() {
        selectedImage = image;
      });

      widget.onImageSelected?.call(image);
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