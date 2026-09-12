import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:image_picker/image_picker.dart';

class CustomImagePicker extends StatefulWidget {
  final double imageWidth; 
  final double? editIconWidth;
  final String? initialImageUrl;
  final ValueChanged<File?>? onImageSelected;

  const CustomImagePicker({
    super.key,
    required this.imageWidth,
    this.editIconWidth,
    this.initialImageUrl,
    this.onImageSelected,
  });

  @override
  State<CustomImagePicker> createState() =>
      _CustomImagePickerState();
}

class _CustomImagePickerState extends State<CustomImagePicker> {
  File? selectedImage;

  @override
  void didUpdateWidget(covariant CustomImagePicker oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.initialImageUrl != widget.initialImageUrl &&
        selectedImage == null) {
      setState(() {});
    }
  }

  Future<void> pickImage() async {

    final pickedFile = await ImagePicker().pickImage(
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
                      child: widget.initialImageUrl != null &&
                              widget.initialImageUrl!.isNotEmpty
                          ? Image.network(
                              widget.initialImageUrl!,
                              fit: BoxFit.cover,
                              errorBuilder: (_, __, ___) => Image.asset(
                                'assets/pfp.png',
                                fit: BoxFit.cover,
                              ),
                            )
                          : Image.asset(
                              'assets/pfp.png',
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