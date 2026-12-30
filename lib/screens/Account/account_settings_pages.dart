import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart' show PostgrestException;
import 'package:deer_bookclub_app/models/goodreads_book.dart';
import 'package:deer_bookclub_app/models/interest_catalog.dart';
import 'package:deer_bookclub_app/services/profile_service.dart';
import 'package:deer_bookclub_app/widgets/Fields/animated_text_area.dart';
import 'package:deer_bookclub_app/widgets/Fields/custom_input_field.dart';
import 'package:deer_bookclub_app/widgets/Fields/field_label.dart';
import 'package:deer_bookclub_app/widgets/avatars/profile_avatar_editor.dart';
import 'package:deer_bookclub_app/widgets/avatars/user_avatar.dart';
import 'package:deer_bookclub_app/widgets/buttons/gender_selector.dart';
import 'package:deer_bookclub_app/widgets/goodreads/goodreads_link_field.dart';
import 'package:deer_bookclub_app/widgets/interests/interest_chips.dart';
import 'package:deer_bookclub_app/widgets/settings/settings_form_page.dart';

// The account settings pages that share their content with profile setup:
//   ProfileSettingsPage, InterestsSettingsPage, GoodreadsLinkSettingsPage
// Each gets the profile row and closes with true after saving.

/// Picture, username, bio and gender.
class ProfileSettingsPage extends StatefulWidget {
  final Map<String, dynamic> profile;
  const ProfileSettingsPage({super.key, required this.profile});

  @override
  State<ProfileSettingsPage> createState() => _ProfileSettingsPageState();
}

class _ProfileSettingsPageState extends State<ProfileSettingsPage> {
  late final String _oldName =
      ((widget.profile['username'] as String?) ?? '').trim();
  late final String _oldBio = ((widget.profile['bio'] as String?) ?? '').trim();
  late final String? _oldGender = widget.profile['gender'] as String?;

  late final _name = TextEditingController(text: _oldName);
  late final _bio = TextEditingController(text: _oldBio);
  final _bioFocus = FocusNode();
  late String? _gender = _oldGender;
  late AvatarSelection _avatar = _savedAvatar();
  late final String? _oldDefault = _avatar.defaultId;

  AvatarSelection _savedAvatar() {
    final saved = widget.profile['avatar_url'] as String?;
    return AvatarRef.isCustom(saved)
        ? AvatarSelection(remoteUrl: saved)
        : AvatarSelection(defaultId: AvatarRef.isDefault(saved) ? saved : null);
  }

  bool get _avatarChanged =>
      _avatar.file != null ||
      (_avatar.defaultId != null && _avatar.defaultId != _oldDefault);

  @override
  void initState() {
    super.initState();
    _oldDefault; // read it before the picture can change
    _name.addListener(_refresh);
    _bio.addListener(_refresh);
  }

  void _refresh() => setState(() {});

  @override
  void dispose() {
    _name.dispose();
    _bio.dispose();
    _bioFocus.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    final file = _avatar.file;
    try {
      await ProfileService.applyUpdates({
        'username': _name.text.trim(),
        'bio': ProfileService.cleanBio(_bio.text),
        'gender': _gender,
        if (_avatarChanged)
          'avatar_url': file != null
              ? await ProfileService.uploadAvatar(file)
              : _avatar.defaultId,
      }, avatarFile: file);
    } on PostgrestException catch (e) {
      // usernames are unique
      if (e.code == '23505') {
        throw const SettingsProblem('That username is already taken.');
      }
      rethrow;
    }
  }

  @override
  Widget build(BuildContext context) {
    final name = _name.text.trim();
    // an older name that breaks today's rules can stay as it is
    final error =
        name == _oldName ? null : ProfileService.validateUsername(name);
    return SettingsFormPage(
      title: 'Your profile',
      subtitle: 'This is how other readers see you.',
      changed: _avatarChanged ||
          name != _oldName ||
          _bio.text.trim() != _oldBio ||
          _gender != _oldGender,
      valid: error == null,
      onSave: _save,
      children: [
        LayoutBuilder(
          builder: (context, c) => Center(
            child: ProfileAvatarEditor(
              selection: _avatar,
              avatarSize: 136,
              availableWidth: c.maxWidth,
              onChanged: (v) => setState(() => _avatar = v),
            ),
          ),
        ),
        const SizedBox(height: 28),
        CustomInputField(
          label: 'Username',
          textController: _name,
          enableError: error != null,
          errorMessage: error,
        ),
        const SizedBox(height: 20),
        const FieldLabel('Bio (optional)'),
        const SizedBox(height: 8),
        AnimatedTextArea(
          controller: _bio,
          focusNode: _bioFocus,
          hint: 'Tell the club a little about your reading life',
          maxLength: ProfileService.bioMaxLength,
          height: 96,
        ),
        const SizedBox(height: 20),
        const FieldLabel('Gender (optional)'),
        const SizedBox(height: 8),
        GenderSelector(
          value: _gender,
          onChanged: (g) => setState(() => _gender = g),
        ),
      ],
    );
  }
}

class InterestsSettingsPage extends StatefulWidget {
  final Map<String, dynamic> profile;
  const InterestsSettingsPage({super.key, required this.profile});

  @override
  State<InterestsSettingsPage> createState() => _InterestsSettingsPageState();
}

class _InterestsSettingsPageState extends State<InterestsSettingsPage> {
  late final _old =
      Set<String>.from((widget.profile['interests'] as List?) ?? const []);
  late final _picked = InterestSelection(_old)
    ..addListener(() => setState(() {}));

  @override
  void dispose() {
    _picked.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => SettingsFormPage(
        title: 'What do you love to read?',
        subtitle:
            'Pick at least ${InterestSelection.min}. We use this to suggest clubs and people to follow.',
        changed: !_picked.sameAs(_old),
        valid: _picked.isValidForSettings, // none, or at least 3
        onSave: () => ProfileService.saveInterests(_picked.value.toList()),
        children: [
          InterestChips(selection: _picked),
          const SizedBox(height: 20),
          Center(
            child:
                InterestCounter(selection: _picked, emptyText: 'None picked'),
          ),
        ],
      );
}

class GoodreadsLinkSettingsPage extends StatefulWidget {
  final Map<String, dynamic> profile;
  const GoodreadsLinkSettingsPage({super.key, required this.profile});

  @override
  State<GoodreadsLinkSettingsPage> createState() =>
      _GoodreadsLinkSettingsPageState();
}

class _GoodreadsLinkSettingsPageState extends State<GoodreadsLinkSettingsPage> {
  late final String _old =
      ((widget.profile['goodreads_url'] as String?) ?? '').trim();
  late final _link = TextEditingController(text: _old);
  String? _error;

  @override
  void dispose() {
    _link.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    final text = _link.text.trim();
    final link = GoodreadsUrl.extract(text);
    if (text.isNotEmpty && link == null) {
      setState(() => _error = GoodreadsLinkField.invalidMessage);
      throw const SettingsProblem(); // said under the field
    }
    await ProfileService.applyUpdates({'goodreads_url': link});
  }

  @override
  Widget build(BuildContext context) => SettingsFormPage(
        title: 'Your Goodreads profile',
        subtitle:
            'This only links your profile so other readers can find you. Clear the link to remove it.',
        changed: _link.text.trim() != _old,
        onSave: _save,
        children: [
          GoodreadsLinkField(
            controller: _link,
            error: _error,
            onChanged: () => setState(() => _error = null),
          ),
        ],
      );
}
