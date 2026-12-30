import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:deer_bookclub_app/models/book.dart';
import 'package:deer_bookclub_app/services/image_crop_service.dart';
import 'package:deer_bookclub_app/widgets/Fields/custom_input_field.dart';
import 'package:deer_bookclub_app/widgets/headers/footer.dart';
import 'package:deer_bookclub_app/widgets/headers/go_back_header_tab.dart';
import 'package:deer_bookclub_app/widgets/theme/app_colors.dart';

/// What the page hands back to the homepage.
class BookEdit {
  final String title;
  final File? cover; // null = cover unchanged
  final bool delete;
  const BookEdit({required this.title, this.cover, this.delete = false});
}

class EditBookPage extends StatefulWidget {
  final Book book;
  const EditBookPage({super.key, required this.book});

  @override
  State<EditBookPage> createState() => _EditBookPageState();
}

class _EditBookPageState extends State<EditBookPage> {
  late final _title = TextEditingController(text: widget.book.title);
  File? _cover;

  @override
  void initState() {
    super.initState();
    _title.addListener(() => setState(() {}));
  }

  @override
  void dispose() {
    _title.dispose();
    super.dispose();
  }

  String? get _titleError {
    final t = _title.text.trim();
    if (t.isEmpty) return 'Book name must not be empty';
    if (t.length > 100) return 'Book name must be 100 characters or less';
    return null;
  }

  bool get _changed =>
      _titleError == null &&
      (_title.text.trim() != widget.book.title || _cover != null);

  Future<void> _pickCover() async {
    final cropped =
        await ImageCropService.pickAndCrop(context, CropShape.bookCover);
    if (cropped == null || !mounted) return;
    setState(() => _cover = cropped);
  }

  Future<void> _confirmDelete() async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Delete this book?'),
        content: const Text('It will be removed from your library.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: Text('Delete',
                style: TextStyle(color: context.colors.accent)),
          ),
        ],
      ),
    );
    if (ok != true || !mounted) return;
    Navigator.pop(context, BookEdit(title: widget.book.title, delete: true));
  }

  Widget _coverImage() {
    final file = _cover ??
        (widget.book.coverPath == null ? null : File(widget.book.coverPath!));
    Widget placeholder() =>
        Image.asset('assets/bookplaceholder.png', fit: BoxFit.cover);

    if (file == null) return placeholder();
    return Image.file(file,
        fit: BoxFit.cover, errorBuilder: (_, __, ___) => placeholder());
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: context.colors.page,
      body: Stack(
        children: [
          SafeArea(
            child: SingleChildScrollView(
              padding: EdgeInsets.only(
                top: (125 - MediaQuery.paddingOf(context).top).clamp(0.0, 125.0),
                left: 15,
                right: 15,
                bottom: 140,
              ),
              child: Column(
                children: [
                  GestureDetector(
                    onTap: _pickCover,
                    child: Stack(
                      children: [
                        ClipRRect(
                          borderRadius: BorderRadius.circular(12),
                          child: SizedBox(
                              width: 150, height: 225, child: _coverImage()),
                        ),
                        Positioned(
                          right: 10,
                          top: 10,
                          child: CircleAvatar(
                            radius: 18,
                            backgroundColor: context.colors.card,
                            child: SvgPicture.asset('assets/svgs/edit_pen.svg',
                                width: 16),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 60),
                  CustomInputField(
                    label: 'Book Name',
                    textController: _title,
                    enableError: _titleError != null,
                    errorMessage: _titleError,
                  ),
                  const SizedBox(height: 50),
                  Footer(
                    description: 'Done with this book?',
                    link: 'Delete Book',
                    onTap: _confirmDelete,
                  ),
                ],
              ),
            ),
          ),
          GoBackHeaderTab(
            pageName: 'Edit Book',
            goBackLabel: 'Cancel',
            onPressed: () => Navigator.pop(context),
            icon: 'assets/svgs/check.svg',
            iconOpacity: _changed ? 1.0 : 0.0,
            onIconPressed: _changed
                ? () => Navigator.pop(context,
                    BookEdit(title: _title.text.trim(), cover: _cover))
                : null,
          ),
        ],
      ),
    );
  }
}