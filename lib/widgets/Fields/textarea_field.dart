import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:deer_bookclub_app/widgets/theme/app_colors.dart';

class CustomTextareaField extends StatefulWidget {
  final String label;
  final int? maxLength;
  final double height;
  final TextEditingController controller;

  const CustomTextareaField({
    super.key,
    required this.label,
    this.maxLength = 225,
    this.height = 220,
    required this.controller,
  });

  @override
  State<CustomTextareaField> createState() =>
      _CustomTextareaFieldState();
}

class _CustomTextareaFieldState extends State<CustomTextareaField> {

  // final TextEditingController controller =
  //     TextEditingController();

  @override
  Widget build(BuildContext context) {

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [

        Padding(
          padding: const EdgeInsets.only(left: 14),
          child: Text(
            widget.label,
            style: GoogleFonts.figtree(
              fontSize: 14,
              color: context.colors.textFaint,
            ),
          ),
        ),

        const SizedBox(height: 8),

        SizedBox(
          height: widget.height,

          child: TextFormField(
            controller: widget.controller,

            expands: true,
            maxLines: null,
            minLines: null,

            maxLength: widget.maxLength,

            textAlignVertical: TextAlignVertical.top,

            style: GoogleFonts.breeSerif(
              fontSize: 15,
              color: context.colors.text,
            ),

            decoration: InputDecoration(
              counterText: "",

              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(10),
                borderSide: BorderSide(
                  color: context.colors.fieldBorder,
                  width: 1.0,
                ),
              ),

              focusedBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(10),
                borderSide: BorderSide(
                  color: context.colors.accent,
                  width: 1.0,
                ),
              ),

              contentPadding: const EdgeInsets.only(
                left: 22,
                right: 22,
                top: 18,
                bottom: 18,
              ),
            ),

            onChanged: (_) {
              setState(() {});
            },
          ),
        ),

        const SizedBox(height: 6),

        Align(
          alignment: Alignment.centerRight,
          child: Text(
            "${widget.controller.text.length} / ${widget.maxLength}",
            style: GoogleFonts.figtree(
              fontSize: 12,
              color: context.colors.textFaint,
            ),
          ),
        ),
      ],
    );
  }
}