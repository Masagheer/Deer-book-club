import 'package:flutter/material.dart';
import 'package:deer_bookclub_app/widgets/headers/go_back_header_tab.dart';
import 'package:deer_bookclub_app/widgets/headers/page_heading.dart';
import 'package:deer_bookclub_app/widgets/buttons/gradient_button.dart';
import 'package:deer_bookclub_app/widgets/Fields/custom_input_field.dart';
import 'package:deer_bookclub_app/widgets/Fields/textarea_field.dart';
import 'package:deer_bookclub_app/services/network_guard.dart';
import 'package:deer_bookclub_app/services/support_service.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:deer_bookclub_app/widgets/theme/app_colors.dart';

class ReportAnIssuePage extends StatefulWidget {
  const ReportAnIssuePage({
    super.key,
  });

  @override
  State<ReportAnIssuePage> createState() => _ReportAnIssuePageState();
}

class _ReportAnIssuePageState extends State<ReportAnIssuePage> {
  final titleController = TextEditingController();
  final descriptionController = TextEditingController();
  bool isSending = false;

  @override
  void dispose() {
    titleController.dispose();
    descriptionController.dispose();
    super.dispose();
  }

  void _showMessage(String text) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(text)),
    );
  }

  Future<void> _submit() async {
    if (isSending) return;

    final title = titleController.text.trim();
    final description = descriptionController.text.trim();

    if (title.isEmpty || description.length < 5) {
      _showMessage('Please add a title and a description.');
      return;
    }

    final online = await NetworkGuard.ensureOnline(
      context,
      message: 'You\'re not connected to the internet.',
    );
    if (!online || !mounted) return;

    setState(() => isSending = true);

    try {
      await SupportService.send(
        type: SupportRequestType.bug,
        subject: title,
        message: description,
      );

      if (!mounted) return;
      _showMessage('Thanks! Your report was submitted.');
      Navigator.pop(context);
    } catch (error) {
      debugPrint('REPORT ISSUE ERROR: $error');
      if (!mounted) return;
      setState(() => isSending = false);
      _showMessage('Could not submit your report. Please try again.');
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: context.colors.page,
      body: Stack(
        children: [
          SafeArea(
            child: Padding(
              padding: const EdgeInsets.only(top: 70, left: 30, right: 30),
              child: SingleChildScrollView(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.start,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Heading & Subtitle
                    const HeadingAndSubtitle(
                      heading: "Bug Report",
                      subtitle: "What went wrong?",
                    ),
                    const SizedBox(height: 60),

                    Column(
                      children: [
                        CustomInputField(
                          label: "Report Title",
                          textController: titleController,
                        ),
                        const SizedBox(height: 20),
                        CustomTextareaField(
                          label: "Report Description",
                          controller: descriptionController,
                        ),
                        Text(
                          "*The more details you provide, the easier it is for us to fix the issue.",
                          style: GoogleFonts.figtree(
                            fontSize: 13,
                            color: context.colors.textFaint,
                            fontStyle: FontStyle.italic,
                          ),
                        ),
                      ],
                    ),

                    const SizedBox(height: 50),

                    // CTA Button
                    GradientButton(
                      label: isSending ? "Submitting..." : "Submit Report",
                      onPressed: _submit,
                    ),
                  ],
                ),
              ),
            ),
          ),

          // HEADER
          GoBackHeaderTab(
            pageName: "Report an Issue",
            goBackLabel: "Cancel",
            onPressed: () {
              Navigator.pop(context);
            },
          ),
        ],
      ),
    );
  }
}