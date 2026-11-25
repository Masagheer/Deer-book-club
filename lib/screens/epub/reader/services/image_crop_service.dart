import 'dart:io';
import 'package:flutter/material.dart';
import 'package:image_cropper/image_cropper.dart';
import 'package:image_picker/image_picker.dart';

enum CropShape { circle, bookCover }

class ImageCropService {
  static final ImagePicker _picker = ImagePicker();

  /// Opens the gallery, then the crop screen. Returns null if cancelled.
  static Future<File?> pickAndCrop(CropShape shape) async {
    final picked = await _picker.pickImage(source: ImageSource.gallery);
    if (picked == null) return null;

    final isCircle = shape == CropShape.circle;

    final cropped = await ImageCropper().cropImage(
      sourcePath: picked.path,
      // 1:1 for circle images, 2:3 portrait for book covers
      aspectRatio: isCircle
          ? const CropAspectRatio(ratioX: 1, ratioY: 1)
          : const CropAspectRatio(ratioX: 2, ratioY: 3),
      compressFormat: ImageCompressFormat.jpg,
      compressQuality: 85,
      maxWidth: isCircle ? 800 : 800,
      maxHeight: isCircle ? 800 : 1200,
      uiSettings: [
        AndroidUiSettings(
          toolbarTitle: isCircle ? 'Crop photo' : 'Crop cover',
          toolbarColor: Colors.white,
          toolbarWidgetColor: Colors.black,
          activeControlsWidgetColor: const Color(0xFFE74265),
          cropStyle: isCircle ? CropStyle.circle : CropStyle.rectangle,
          lockAspectRatio: true,
          hideBottomControls: true,
          showCropGrid: false,
        ),
        IOSUiSettings(
          title: isCircle ? 'Crop photo' : 'Crop cover',
          cropStyle: isCircle ? CropStyle.circle : CropStyle.rectangle,
          aspectRatioLockEnabled: true,
          resetAspectRatioEnabled: false,
          aspectRatioPickerButtonHidden: true,
        ),
      ],
    );

    if (cropped == null) return null;
    return File(cropped.path);
  }
}