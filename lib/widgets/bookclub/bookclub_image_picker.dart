import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:deer_bookclub_app/services/image_cache.dart';
import 'package:deer_bookclub_app/services/image_crop_service.dart';
import 'package:deer_bookclub_app/widgets/theme/app_colors.dart';

/// A club's round picture with an edit pen: pick one and crop it.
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
