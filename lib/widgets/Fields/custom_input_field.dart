import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';

// InputFormField Widget
class CustomInputField extends StatelessWidget{
  final String label;
  final TextEditingController? textController;
  final bool enableError;
  final String? errorMessage;
  final bool obscureText;

  const CustomInputField({
    super.key,
    required this.label,
    this.textController,
    this.enableError = false,
    this.errorMessage,
    this.obscureText = false,
  });

  @override
  Widget build(BuildContext context){
    return TextFormField(
      controller: textController,
      style: GoogleFonts.breeSerif(
        fontSize: 15,
        color: Colors.black,
      ),

      decoration: InputDecoration(
        labelText: label,

        // errors
        errorText: enableError ? errorMessage : null,
        errorMaxLines: 2,
        errorStyle: GoogleFonts.figtree(
          fontSize: 12,
          color: const Color(0xFFE7425A),
        ),

        labelStyle: GoogleFonts.figtree(
          fontSize: 14,
          color: const Color(0xFFA2A2A2),
        ),

        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(10),
          borderSide: const BorderSide(
            color: Color(0xFFE6E6E6),
            width: 1.2,
          ),
        ),

        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(10),
          borderSide: const BorderSide(
            color: Color(0xFFF16E88),
            width: 1.2,
          ),
        ),

        // Red border when there's an error and field isn't focused
        errorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(10),
          borderSide: const BorderSide(
            color: Color(0xFFE7425A),
            width: 1.2,
          ),
        ),

        // Red border when there's an error and field IS focused
        focusedErrorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(10),
          borderSide: const BorderSide(
            color: Color(0xFFE7425A),
            width: 1.4,
          ),
        ),

        contentPadding: const EdgeInsets.symmetric(
          horizontal: 22,
          vertical: 13,
        ),
      ),
    );
  }
}

class PlainInputField extends StatefulWidget {
  final String placeholder;
  final VoidCallback onClose;
  final ValueChanged<String>? onChanged;
  final TextEditingController? controller;
  final bool? maxLengthError;
  final ValueChanged<bool>? onValidationChanged;

  /// Stops typing past this many characters. Null = no limit while typing.
  final int? maxLength;

  const PlainInputField({
    super.key,
    required this.placeholder,
    required this.onClose,
    this.onChanged,
    this.controller,
    this.maxLengthError,
    this.onValidationChanged,
    this.maxLength,
  });

  @override
  State<PlainInputField> createState() => _PlainInputFieldState();
}

class _PlainInputFieldState extends State<PlainInputField> {
  late final TextEditingController _controller;
  bool _ownsController = false;

  @override
  void initState() {
    super.initState();

    if (widget.controller != null) {
      _controller = widget.controller!;
    } else {
      _controller = TextEditingController();
      _ownsController = true;
    }
  }

  @override
  void dispose() {
    if (_ownsController) {
      _controller.dispose();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context){
    return Stack(
      children: [
        TextFormField(
          controller: _controller,
          inputFormatters: [
            if (widget.maxLength != null)
              LengthLimitingTextInputFormatter(widget.maxLength),
          ],
          // onChanged: widget.onChanged,
          onChanged: (value) {
            widget.onChanged?.call(value);

            final isValid = value.length <= 255;
            widget.onValidationChanged?.call(isValid);
          },
          validator: (value) {
            if (value != null && value.length > 255) {
              return 'Max Limit reached';
            }

            return null;
          },
          autovalidateMode: AutovalidateMode.onUserInteraction,
          style: GoogleFonts.breeSerif(
            fontSize: 15,
            color: Colors.black,
          ),

          decoration: InputDecoration(
            hintText: widget.placeholder,
            hintStyle: GoogleFonts.figtree(
              fontSize: 14,
              color: Color(0xFFA2A2A2),
            ),

            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(10),
              borderSide: BorderSide(
                color: Color(0xFFE6E6E6),
                width: 1.0,
              )
            ),

            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(10),
              borderSide: BorderSide(
                color: Color(0xFFF16E88),
                width: 1.0,
              )
            ),

            contentPadding: EdgeInsets.symmetric(
              horizontal: 22,
              vertical: 13,
            ),

            suffixIcon: IconButton(
              onPressed: widget.onClose, 
              icon: Icon(Icons.close,
              size: 18,
              color: Color(0xFFE74265),
              )
            ),
          ),
        ),

        // Positioned(
        //   top: 25,
        //   right: 50,
        //   child: 
        //   GestureDetector(
        //       child: SvgPicture.asset('assets/svgs/close.svg',
        //       width: 16,
        //       height: 16,
        //     ),
        //   )
        // ),
      ],
    );
  }
}
