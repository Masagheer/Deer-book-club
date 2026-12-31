// import 'dart:io';
// import 'package:deer_bookclub_app/widgets/theme/app_colors.dart';
import 'package:deer_bookclub_app/widgets/theme/app_colors.dart';
import 'package:flutter/material.dart';
// import 'package:image_cropper/image_cropper.dart';
// import 'package:image_picker/image_picker.dart';

// enum CropShape { circle, bookCover }

// class ImageCropService {
//   static final ImagePicker _picker = ImagePicker();

//   /// Opens the gallery, then the crop screen. Returns null if cancelled.
//   static Future<File?> pickAndCrop(CropShape shape) async {
//     final picked = await _picker.pickImage(source: ImageSource.gallery);
//     if (picked == null) return null;

//     final isCircle = shape == CropShape.circle;

//     final cropped = await ImageCropper().cropImage(
//       sourcePath: picked.path,
//       // 1:1 for circle images, 2:3 portrait for book covers
//       aspectRatio: isCircle
//           ? const CropAspectRatio(ratioX: 1, ratioY: 1)
//           : const CropAspectRatio(ratioX: 2, ratioY: 3),
//       compressFormat: ImageCompressFormat.jpg,
//       compressQuality: 85,
//       maxWidth: isCircle ? 800 : 800,
//       maxHeight: isCircle ? 800 : 1200,
//       uiSettings: [
//         AndroidUiSettings(
//           toolbarTitle: isCircle ? 'Crop photo' : 'Crop cover',
//           toolbarColor: Colors.white,
//           toolbarWidgetColor: Colors.black,
//           activeControlsWidgetColor: const Color(0xFFE74265),
//           cropStyle: isCircle ? CropStyle.circle : CropStyle.rectangle,
//           lockAspectRatio: true,
//           hideBottomControls: true,
//           showCropGrid: false,
//         ),
//         IOSUiSettings(
//           title: isCircle ? 'Crop photo' : 'Crop cover',
//           cropStyle: isCircle ? CropStyle.circle : CropStyle.rectangle,
//           aspectRatioLockEnabled: true,
//           resetAspectRatioEnabled: false,
//           aspectRatioPickerButtonHidden: true,
//         ),
//       ],
//     );

//     if (cropped == null) return null;
//     return File(cropped.path);
//   }
// }

import 'dart:io';
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:deer_bookclub_app/widgets/theme/app_colors.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_image_compress/flutter_image_compress.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:image_picker/image_picker.dart';

enum CropShape { circle, bookCover }

class ImageCropService {
  static final ImagePicker _picker = ImagePicker();

  /// Gallery -> full-screen crop screen. Returns null if cancelled.
  static Future<File?> pickAndCrop(
    BuildContext context,
    CropShape shape,
  ) async {
    final picked = await _picker.pickImage(source: ImageSource.gallery);
    if (picked == null || !context.mounted) return null;

    return Navigator.of(context).push<File>(
      MaterialPageRoute(
        fullscreenDialog: true,
        builder: (_) => ImageCropScreen(file: File(picked.path), shape: shape),
      ),
    );
  }
}

class ImageCropScreen extends StatefulWidget {
  final File file;
  final CropShape shape;

  const ImageCropScreen({super.key, required this.file, required this.shape});

  @override
  State<ImageCropScreen> createState() => _ImageCropScreenState();
}

class _ImageCropScreenState extends State<ImageCropScreen> {

  final _boundaryKey = GlobalKey();
  final _controller = TransformationController();
  ui.Image? _image;
  bool _saving = false;
  Size _box = Size.zero;

  bool get _isCircle => widget.shape == CropShape.circle;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    final bytes = await widget.file.readAsBytes();
    final img = await decodeImageFromList(bytes);
    if (!mounted) return;
    setState(() => _image = img);
  }

  /// Image size scaled so it just covers the crop box
  Size _coverSize(Size box) {
    final img = _image!;
    final scale = math.max(box.width / img.width, box.height / img.height);
    return Size(img.width * scale, img.height * scale);
  }

  void _centerImage(Size box) {
    final cover = _coverSize(box);
    _controller.value = Matrix4.translationValues(
      -(cover.width - box.width) / 2,
      -(cover.height - box.height) / 2,
      0,
    );
  }

  Future<void> _done() async {
    if (_saving) return;
    setState(() => _saving = true);

    try {
      final boundary = _boundaryKey.currentContext!.findRenderObject()
          as RenderRepaintBoundary;

      final targetWidth = 800.0;
      final captured =
          await boundary.toImage(pixelRatio: targetWidth / _box.width);
      final data = await captured.toByteData(format: ui.ImageByteFormat.png);

      final stamp = DateTime.now().millisecondsSinceEpoch;
      final pngFile = File('${Directory.systemTemp.path}/crop_$stamp.png');
      await pngFile.writeAsBytes(data!.buffer.asUint8List());

      // Your upload code expects a JPEG
      final jpg = await FlutterImageCompress.compressAndGetFile(
        pngFile.path,
        '${Directory.systemTemp.path}/crop_$stamp.jpg',
        format: CompressFormat.jpeg,
        quality: 85,
      );
      await pngFile.delete();

      if (!mounted) return;
      Navigator.pop(context, jpg == null ? null : File(jpg.path));
    } catch (e) {
      debugPrint('CROP ERROR: $e');
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.of(context).size;

    // crop box: full width minus margin, capped by height
    double w = size.width - 40;
    double h = _isCircle ? w : w * 1.5; // book cover is 2:3
    final maxH = size.height * 0.6;
    if (h > maxH) {
      h = maxH;
      w = _isCircle ? h : h / 1.5;
    }
    final box = Size(w, h);

    if (_image != null && _box != box) {
      _box = box;
      WidgetsBinding.instance.addPostFrameCallback((_) => _centerImage(box));
    }

    return Scaffold(
      backgroundColor: Colors.black,
      body: SafeArea(
        child: Column(
          children: [
            // TOP BAR: big tap targets
            SizedBox(
              height: 64,
              child: Row(
                children: [
                  _barButton(Icons.close, () => Navigator.pop(context)),
                  Expanded(
                    child: Text(
                      _isCircle ? 'Crop photo' : 'Crop cover',
                      textAlign: TextAlign.center,
                      style: GoogleFonts.figtree(
                        color: Colors.white,
                        fontSize: 18,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                  _saving
                      ? const SizedBox(
                          width: 64,
                          child: Center(
                            child: SizedBox(
                              width: 22,
                              height: 22,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                color: Colors.white,
                              ),
                            ),
                          ),
                        )
                      : _barButton(Icons.check, _done, color: context.colors.brand),
                ],
              ),
            ),

            // CROP AREA
            Expanded(
              child: Center(
                child: _image == null
                    ? const CircularProgressIndicator(color: Colors.white)
                    : SizedBox(
                        width: box.width,
                        height: box.height,
                        child: Stack(
                          clipBehavior: Clip.none,
                          children: [
                            RepaintBoundary(
                              key: _boundaryKey,
                              child: ClipRect(
                                child: InteractiveViewer(
                                  transformationController: _controller,
                                  constrained: false,
                                  minScale: 1,
                                  maxScale: 5,
                                  boundaryMargin: EdgeInsets.zero,
                                  child: SizedBox(
                                    width: _coverSize(box).width,
                                    height: _coverSize(box).height,
                                    child: RawImage(
                                      image: _image,
                                      fit: BoxFit.fill,
                                    ),
                                  ),
                                ),
                              ),
                            ),
                            // dark mask with the circle / rounded-rect hole
                            Positioned.fill(
                              child: IgnorePointer(
                                child: CustomPaint(
                                  painter: _MaskPainter(isCircle: _isCircle),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
              ),
            ),

            Padding(
              padding: const EdgeInsets.only(bottom: 24, top: 8),
              child: Text(
                'Pinch to zoom, drag to move',
                style: GoogleFonts.figtree(color: Colors.white70, fontSize: 14),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _barButton(IconData icon, VoidCallback onTap,
      {Color color = Colors.white}) {
    return InkResponse(
      onTap: onTap,
      radius: 32,
      child: SizedBox(
        width: 64,
        height: 64,
        child: Icon(icon, color: color, size: 30),
      ),
    );
  }
}

class _MaskPainter extends CustomPainter {
  final bool isCircle;
  _MaskPainter({required this.isCircle});

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;

    final hole = Path()
      ..addRRect(
        isCircle
            ? RRect.fromRectAndRadius(rect, Radius.circular(size.width / 2))
            : RRect.fromRectAndRadius(rect, const Radius.circular(12)),
      );

    final outside = Path()..addRect(rect);   // was rect.inflate(3000)
    final mask = Path.combine(PathOperation.difference, outside, hole);

    canvas.drawPath(mask, Paint()..color = Colors.black.withOpacity(0.65));
  }

  @override
  bool shouldRepaint(covariant _MaskPainter old) => old.isCircle != isCircle;
}