import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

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
              color: const Color(0xFFA2A2A2),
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
              color: Colors.black,
            ),

            decoration: InputDecoration(
              counterText: "",

              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(10),
                borderSide: const BorderSide(
                  color: Color(0xFFE6E6E6),
                  width: 1.0,
                ),
              ),

              focusedBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(10),
                borderSide: const BorderSide(
                  color: Color(0xFFF16E88),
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
              color: const Color(0xFFA2A2A2),
            ),
          ),
        ),
      ],
    );
  }
}