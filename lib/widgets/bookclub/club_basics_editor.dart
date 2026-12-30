import 'dart:io';
import 'package:flutter/material.dart';
import 'package:deer_bookclub_app/screens/bookclub/create_new_bookclub.dart'
    show BookclubImagePicker;
import 'package:deer_bookclub_app/services/bookclub_service.dart';
import 'package:deer_bookclub_app/widgets/Fields/animated_text_area.dart';
import 'package:deer_bookclub_app/widgets/Fields/custom_input_field.dart';
import 'package:deer_bookclub_app/widgets/Fields/field_label.dart';

/// Picture, name and tagline of a club. Used in onboarding and in the club's
/// settings.
class ClubBasicsEditor extends StatefulWidget {
  final String? imageUrl;
  final TextEditingController name;
  final TextEditingController tagline;
  final String? nameError;
  final ValueChanged<File?> onImage;
  const ClubBasicsEditor({
    super.key,
    required this.imageUrl,
    required this.name,
    required this.tagline,
    required this.nameError,
    required this.onImage,
  });

  @override
  State<ClubBasicsEditor> createState() => _ClubBasicsEditorState();
}

class _ClubBasicsEditorState extends State<ClubBasicsEditor> {
  final _taglineFocus = FocusNode();

  @override
  void dispose() {
    _taglineFocus.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          BookclubImagePicker(
            imageWidth: 136,
            editIconWidth: 34,
            imageUrl: widget.imageUrl,
            onImageSelected: widget.onImage,
          ),
          const SizedBox(height: 28),
          CustomInputField(
            label: 'Bookclub name',
            textController: widget.name,
            enableError: widget.nameError != null,
            errorMessage: widget.nameError,
          ),
          const SizedBox(height: 20),
          const FieldLabel('Tagline (optional)'),
          const SizedBox(height: 8),
          AnimatedTextArea(
            controller: widget.tagline,
            focusNode: _taglineFocus,
            hint: 'One line about your bookclub, like "Slow reads and strong tea"',
            maxLength: BookclubService.taglineMaxLength,
            height: 88,
          ),
        ],
      );
}
