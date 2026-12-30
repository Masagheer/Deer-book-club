import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:google_fonts/google_fonts.dart';
// import 'package:image_picker/image_picker.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'bookclubs_page.dart';
import 'package:deer_bookclub_app/widgets/Fields/textarea_field.dart';
import 'package:deer_bookclub_app/widgets/Fields/custom_input_field.dart';
import 'package:deer_bookclub_app/widgets/buttons/gradient_button.dart';
import 'package:deer_bookclub_app/widgets/headers/go_back_header_tab.dart';
import 'package:deer_bookclub_app/services/image_crop_service.dart';
import 'package:deer_bookclub_app/widgets/social/social_links_editor.dart';
import 'package:deer_bookclub_app/services/image_cache.dart';
import 'package:deer_bookclub_app/widgets/theme/app_colors.dart';

class CreateNewBookclubPage extends StatefulWidget {
  const CreateNewBookclubPage({super.key});

  @override
  State<CreateNewBookclubPage> createState() => _CreateNewBookclubState();
}

class _CreateNewBookclubState extends State<CreateNewBookclubPage> {
  final bookclubNameController = TextEditingController();
  final bookclubBioController = TextEditingController();

  File? selectedImage;
  bool isCreating = false;

  String? bookclubName;
  String? bookclubBio;

  String? nameError;

  // social media links
  List<String> socialLinks = [];
  bool socialInvalid = false;

  @override
  void initState() {
    super.initState();
    // live feedback once it's too long, or once an error is already showing
    bookclubNameController.addListener(() {
      if (bookclubNameController.text.trim().length > 40 || nameError != null) {
        setState(() => nameError = _validateName(bookclubNameController.text));
      }
    });
  }

  Future<bool> createBookclub() async {
    final user = Supabase.instance.client.auth.currentUser;

    if (user == null) {
      return false;
    }

    final name = bookclubNameController.text.trim();
    final bio = bookclubBioController.text.trim();

    if (name.isEmpty) {
      // Your existing validation/error handling here
      return false;
    }

    try {
      // 1. Create the bookclub and get its ID
      final bookclub = await Supabase.instance.client
          .from('bookclubs')
          .insert({
            'name': name,
            'bio': bio.isEmpty ? null : bio,
            'image_url': null,
            'owner_id': user.id,
            // 'social_links': socialLinks,
          })
          .select('id')
          .single();

      final bookclubId = bookclub['id'] as String;

      if (socialLinks.isNotEmpty) {
        try {
          await Supabase.instance.client.from('bookclub_social_links').insert([
            for (int i = 0; i < socialLinks.length; i++)
              {'bookclub_id': bookclubId, 'url': socialLinks[i], 'position': i},
          ]);
        } catch (e) {
          // the club exists already, so a links failure must not fail the whole create
          debugPrint('SOCIAL LINKS INSERT ERROR: $e');
        }
      }

      // 2. Upload the image if the user selected one
      if (selectedImage != null) {
        final filePath = '$bookclubId/cover.jpg';

        await Supabase.instance.client.storage
            .from('bookclub-images')
            .upload(
              filePath,
              selectedImage!,
              fileOptions: const FileOptions(
                contentType: 'image/jpeg',
                upsert: true,
              ),
            );

        // 3. Get the public URL
        final imageUrl = Supabase.instance.client.storage
            .from('bookclub-images')
            .getPublicUrl(filePath);

        // 4. Save the URL in the bookclub row
        await Supabase.instance.client
            .from('bookclubs')
            .update({
              'image_url': imageUrl,
            })
            .eq('id', bookclubId);
      }

      // 5. Success
      if (mounted) {
        // Your existing success popup/navigation here
      }

      return true;
    } on PostgrestException catch (error) {
      debugPrint('CREATE BOOKCLUB ERROR: ${error.message}');
      return false;
    } on StorageException catch (error) {
      debugPrint('CREATE BOOKCLUB IMAGE ERROR: ${error.message}');
      return false;
    } catch (error) {
      debugPrint('CREATE BOOKCLUB ERROR: $error');
      return false;
    }
  }

  String? _validateName(String value) {
    final t = value.trim();
    if (t.isEmpty) return 'Bookclub name must not be empty';
    if (t.length > 40) return 'Bookclub name must be 40 characters or less';
    return null;
  }

  Future<void> _onCreatePressed() async {
    if (isCreating) return;

    final error = _validateName(bookclubNameController.text);
    if (error != null) {
      setState(() => nameError = error);
      return;
    }

    if (socialInvalid) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('One of your social links isn\'t a valid link.')),
      );
      return;
    }

    FocusScope.of(context).unfocus(); // close the keyboard
    setState(() => isCreating = true);

    try {
      final created = await createBookclub();

      if (!mounted) return;

      if (!created) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Could not create the bookclub.')),
        );
        return;
      }

      Navigator.pushReplacement(
        context,
        MaterialPageRoute(builder: (context) => const BookclubPage()),
      );
    } finally {
      if (mounted) setState(() => isCreating = false);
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
      backgroundColor: context.colors.page,
      body: Stack(
        children: [
          // Tap anywhere outside a field to close the keyboard
          GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: () => FocusScope.of(context).unfocus(),
            child: SafeArea(
              child: SingleChildScrollView(
                keyboardDismissBehavior:
                    ScrollViewKeyboardDismissBehavior.onDrag,
                padding: const EdgeInsets.fromLTRB(20, 63, 20, 40),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    BookclubImagePicker(
                      imageWidth: 100,
                      onImageSelected: (image) {
                        setState(() {
                          selectedImage = image;
                        });
                      },
                    ),
                    const SizedBox(height: 30),
                    CustomInputField(
                      textController: bookclubNameController,
                      label: "Bookclub Name",
                      enableError: nameError != null,
                      errorMessage: nameError,
                    ),
                    const SizedBox(height: 20),
                    CustomTextareaField(
                      controller: bookclubBioController,
                      label: "Bookclub Bio(optional)",
                      maxLength: 225,
                      height: 100,
                    ),
                    // CustomInputField(
                    //   textController: bookclubNameController,
                    //   label: "Bookclub Name",
                    // ),
                    // const SizedBox(height: 20),
                    // CustomTextareaField(
                    //   controller: bookclubBioController,
                    //   label: "Bookclub Bio(optional)",
                    //   height: 100,
                    // ),
                    // const SizedBox(height: 20),
                    const SizedBox(height: 28),
                    Text('Social links (recommended)',
                        style: GoogleFonts.breeSerif(fontSize: 16)),
                    const SizedBox(height: 4),
                    Text(
                      'Members can\'t chat inside the app, so add the places your club talks: WhatsApp, Discord, Instagram, X, anything.',
                      style: GoogleFonts.figtree(fontSize: 12, color: context.colors.textFaint),
                    ),
                    const SizedBox(height: 14),
                    SocialLinksEditor(
                      initialLinks: socialLinks,
                      onChanged: (links, invalid) {
                        socialLinks = links;
                        socialInvalid = invalid;
                      },
                    ),
                    const SizedBox(height: 8),

                    // CTA Button
                    GradientButton(
                      label: isCreating ? "Creating..." : "Create Bookclub",
                      onPressed: _onCreatePressed,
                    ),
                  ],
                ),
              ),
            ),
          ),
          GoBackHeaderTab(
            pageName: "Create Bookclub",
            goBackLabel: "Cancel",
            onPressed: () {
              Navigator.pop(context);
            },
            isLoading: isCreating,
          ),
        ],
      ),
    );
  }
}

class BookclubImagePicker extends StatefulWidget {
  final double imageWidth; 
  final double? editIconWidth;
  final String? imageUrl;
  final ValueChanged<File?>? onImageSelected;

  const BookclubImagePicker({
    super.key,
    required this.imageWidth,
    this.editIconWidth,
    this.imageUrl,
    this.onImageSelected,
  });

  @override
  State<BookclubImagePicker> createState() =>
      _BookclubImagePickerState();
}

class _BookclubImagePickerState extends State<BookclubImagePicker> {
  File? selectedImage;

  Future<void> pickImage() async {
    final pickedFile = await ImageCropService.pickAndCrop(context, CropShape.circle);
    // final pickedFile = await ImageCropService.pickAndCrop(CropShape.circle); // or CropShape.bookCover

    // final pickedFile =
    //     await ImagePicker().pickImage(
    //   source: ImageSource.gallery,
    //   imageQuality: 85,
    // );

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
                color: context.colors.blush,
                image: selectedImage != null
                    ? DecorationImage(
                        image: FileImage(selectedImage!),
                        fit: BoxFit.cover,
                      )
                    : null,
              ),

              child: selectedImage == null
                  ? ClipOval(
                      child: widget.imageUrl != null &&
                              widget.imageUrl!.isNotEmpty
                          ? Image(
                              image: netImage(widget.imageUrl!),
                              fit: BoxFit.cover,
                              errorBuilder:
                                  (context, error, stackTrace) {
                                return Image.asset(
                                  'assets/default_bookclub.png',
                                  fit: BoxFit.cover,
                                );
                              },
                            )
                          : Image.asset(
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
                  color: context.colors.card,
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