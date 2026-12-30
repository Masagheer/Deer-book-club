import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:deer_bookclub_app/services/image_crop_service.dart';
import 'package:deer_bookclub_app/services/image_cache.dart';
import 'package:deer_bookclub_app/widgets/theme/app_colors.dart';

class CircleImagePicker extends StatefulWidget {
  final double imageWidth;
  final double? editIconWidth;
  final String? imageUrl;
  final String placeholderAsset;
  final ValueChanged<File?>? onImageSelected;

  const CircleImagePicker({
    super.key,
    required this.imageWidth,
    required this.placeholderAsset,
    this.editIconWidth,
    this.imageUrl,
    this.onImageSelected,
  });

  @override
  State<CircleImagePicker> createState() => _CircleImagePickerState();
}

class _CircleImagePickerState extends State<CircleImagePicker> {
  File? selectedImage;

  Future<void> pickImage() async {
    // final image = await ImageCropService.pickAndCrop(CropShape.circle);
    final image = await ImageCropService.pickAndCrop(context, CropShape.circle);
    if (image == null || !mounted) return;

    setState(() => selectedImage = image);
    widget.onImageSelected?.call(image);
  }

  Widget _placeholder() =>
      Image.asset(widget.placeholderAsset, fit: BoxFit.cover);

  @override
  Widget build(BuildContext context) {
    final iconSize = widget.editIconWidth ?? widget.imageWidth / 4.375;

    return Center(
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          GestureDetector(
            onTap: pickImage,
            child: Container(
              width: widget.imageWidth,
              height: widget.imageWidth,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: context.colors.blush,
              ),
              child: ClipOval(
                child: selectedImage != null
                    ? Image.file(selectedImage!, fit: BoxFit.cover)
                    : (widget.imageUrl != null && widget.imageUrl!.isNotEmpty)
                        ? Image(
                            image: netImage(widget.imageUrl!, width: kCoverWidth),
                            fit: BoxFit.cover,
                            errorBuilder: (_, __, ___) => _placeholder(),
                          )
                        : _placeholder(),
              ),
            ),
          ),
          Positioned(
            bottom: widget.imageWidth / 26.25,
            right: 8,
            child: GestureDetector(
              onTap: pickImage,
              child: Container(
                width: iconSize,
                height: iconSize,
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
                        ? widget.editIconWidth! - 10.0
                        : widget.imageWidth / 8.5,
                    height: widget.editIconWidth != null
                        ? widget.editIconWidth! - 10.0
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

/// Thin wrappers so existing call sites keep working unchanged.
class CustomImagePicker extends StatelessWidget {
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
  Widget build(BuildContext context) => CircleImagePicker(
        imageWidth: imageWidth,
        editIconWidth: editIconWidth,
        imageUrl: initialImageUrl,
        placeholderAsset: 'assets/pfp.png',
        onImageSelected: onImageSelected,
      );
}

class BookclubImagePicker extends StatelessWidget {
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
  Widget build(BuildContext context) => CircleImagePicker(
        imageWidth: imageWidth,
        editIconWidth: editIconWidth,
        imageUrl: imageUrl,
        placeholderAsset: 'assets/default_bookclub.png',
        onImageSelected: onImageSelected,
      );
}