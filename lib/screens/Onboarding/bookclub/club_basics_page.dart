import 'package:flutter/material.dart';
import 'package:deer_bookclub_app/services/safety_service.dart';
import 'package:deer_bookclub_app/models/club_draft.dart';
import 'package:deer_bookclub_app/screens/bookclub/create_new_bookclub.dart'
    show BookclubImagePicker;
import 'package:deer_bookclub_app/services/bookclub_service.dart';
import 'package:deer_bookclub_app/services/network_guard.dart';
import 'package:deer_bookclub_app/widgets/Fields/animated_text_area.dart';
import 'package:deer_bookclub_app/widgets/Fields/custom_input_field.dart';
import 'package:deer_bookclub_app/widgets/Fields/field_label.dart';
import 'package:deer_bookclub_app/widgets/layout/step_page.dart';
import 'create_club_flow.dart';

/// Create a bookclub, step 1: picture, name and tagline.
class ClubBasicsPage extends StatefulWidget {
  final ClubDraft draft;
  const ClubBasicsPage({super.key, required this.draft});

  @override
  State<ClubBasicsPage> createState() => _ClubBasicsPageState();
}

class _ClubBasicsPageState extends State<ClubBasicsPage> {
  late final _name = TextEditingController(text: widget.draft.name);
  late final _tagline = TextEditingController(text: widget.draft.tagline);
  final _taglineFocus = FocusNode();
  String? _nameError;
  bool _busy = false;

  @override
  void initState() {
    super.initState();
    _name.addListener(_checkName);
  }

  @override
  void dispose() {
    _name.dispose();
    _tagline.dispose();
    _taglineFocus.dispose();
    super.dispose();
  }

  /// Only complain while typing once it's too long or already wrong.
  void _checkName() {
    if (_nameError == null &&
        _name.text.trim().length <= BookclubService.nameMaxLength) {
      return;
    }
    final error = BookclubService.validateName(_name.text);
    if (error != _nameError) setState(() => _nameError = error);
  }

  Future<void> _continue() async {
    if (_busy) return;
    final error = BookclubService.validateName(_name.text);
    if (error != null) {
      setState(() => _nameError = error);
      return;
    }
    FocusScope.of(context).unfocus();
    setState(() => _busy = true);
    try {
      if (!await NetworkGuard.ensureOnline(context) || !mounted) return;
      final d = widget.draft
        ..name = _name.text.trim()
        ..tagline = _tagline.text.trim();
      await BookclubService.saveBasics(d);
      if (!mounted) return;
      openNextClubStep(context, d, ClubStep.basics);
    } catch (e) {
      debugPrint('CLUB BASICS ERROR: $e');
      if (mounted) {
        showNote(context, SafetyService.isBlockedWords(e)
            ? SafetyService.blockedWordsMessage
            : 'Couldn\'t save your bookclub. Please try again.');
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final d = widget.draft;
    return StepPage(
      eyebrow: 'Create a bookclub',
      title: 'Give your bookclub a face',
      subtitle:
          'A picture and a name are how people will recognize it. You can change everything later.',
      step: d.number(ClubStep.basics),
      total: d.total,
      buttonLabel: 'Continue',
      busy: _busy,
      onButton: _continue,
      children: [
        BookclubImagePicker(
          imageWidth: 136,
          editIconWidth: 34,
          imageUrl: d.image?.path ?? d.imageUrl,
          onImageSelected: (image) => d.image = image,
        ),
        const SizedBox(height: 28),
        CustomInputField(
          label: 'Bookclub name',
          textController: _name,
          enableError: _nameError != null,
          errorMessage: _nameError,
        ),
        const SizedBox(height: 20),
        const FieldLabel('Tagline (optional)'),
        const SizedBox(height: 8),
        AnimatedTextArea(
          controller: _tagline,
          focusNode: _taglineFocus,
          hint: 'One line about your bookclub, like "Slow reads and strong tea"',
          maxLength: BookclubService.taglineMaxLength,
          height: 88,
        ),
      ],
    );
  }
}
