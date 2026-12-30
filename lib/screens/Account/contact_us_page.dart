import 'package:flutter/material.dart';
import 'package:deer_bookclub_app/widgets/headers/go_back_header_tab.dart';
import 'package:deer_bookclub_app/widgets/headers/page_heading.dart';
import 'package:deer_bookclub_app/widgets/buttons/gradient_button.dart';
import 'package:deer_bookclub_app/widgets/Fields/custom_input_field.dart';
import 'package:deer_bookclub_app/widgets/Fields/textarea_field.dart';
import 'package:deer_bookclub_app/services/network_guard.dart';
import 'package:deer_bookclub_app/services/support_service.dart';
import 'package:deer_bookclub_app/widgets/theme/app_colors.dart';

class ContactUsPage extends StatefulWidget {
  const ContactUsPage({
    super.key,
  });

  @override
  State<ContactUsPage> createState() => _ContactUsPageState();
}

class _ContactUsPageState extends State<ContactUsPage> {
  final subjectController = TextEditingController();
  final messageController = TextEditingController();
  bool isSending = false;

  @override
  void dispose() {
    subjectController.dispose();
    messageController.dispose();
    super.dispose();
  }

  void _showMessage(String text) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(text)),
    );
  }

  Future<void> _send() async {
    if (isSending) return;

    final subject = subjectController.text.trim();
    final message = messageController.text.trim();

    if (subject.isEmpty || message.length < 5) {
      _showMessage('Please add a subject and a message.');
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
        type: SupportRequestType.contact,
        subject: subject,
        message: message,
      );

      if (!mounted) return;
      _showMessage('Thanks! Your message was sent.');
      Navigator.pop(context);
    } catch (error) {
      debugPrint('CONTACT US ERROR: $error');
      if (!mounted) return;
      setState(() => isSending = false);
      _showMessage('Could not send your message. Please try again.');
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
                      heading: "Need help?",
                      subtitle: "We're happy to hear from you.",
                    ),
                    const SizedBox(height: 60),

                    Column(
                      children: [
                        CustomInputField(
                          label: "Subject",
                          textController: subjectController,
                        ),
                        const SizedBox(height: 20),
                        CustomTextareaField(
                          label: "Message",
                          controller: messageController,
                        ),
                      ],
                    ),

                    const SizedBox(height: 50),

                    // CTA Button
                    GradientButton(
                      label: isSending ? "Sending..." : "Send",
                      onPressed: _send,
                    ),
                  ],
                ),
              ),
            ),
          ),

          // HEADER
          GoBackHeaderTab(
            pageName: "Contact us",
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