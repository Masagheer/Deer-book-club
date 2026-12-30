import 'dart:io';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:deer_bookclub_app/widgets/Fields/image_picker.dart'; // existing pick + crop
import 'package:deer_bookclub_app/widgets/avatars/avatar_preview.dart';
import 'package:deer_bookclub_app/widgets/avatars/default_avatar_picker.dart';
import 'package:deer_bookclub_app/widgets/theme/app_colors.dart';

/// What the user currently has selected. Immutable: build a new one on change.
///  - defaultId: 'pfp1'..'pfp6'
///  - file:      freshly picked + cropped image (not uploaded yet)
///  - remoteUrl: their existing uploaded picture (account settings)
class AvatarSelection {
  final String? defaultId;
  final File? file;
  final String? remoteUrl;
  final int version; // changes on every pick so the preview cross-fades

  const AvatarSelection({
    this.defaultId,
    this.file,
    this.remoteUrl,
    this.version = 0,
  });

  AvatarSelection chooseDefault(String id) =>
      AvatarSelection(defaultId: id, version: version + 1);

  AvatarSelection chooseFile(File f) =>
      AvatarSelection(file: f, version: version + 1);

  /// Which default gets the pink ring (none while a custom image is shown).
  String? get highlightedDefault =>
      (file == null && remoteUrl == null) ? defaultId : null;

  /// Value for UserAvatar when there is no local file.
  String? get previewValue => remoteUrl ?? defaultId;
}

/// Big avatar (tap to upload + crop) + the six defaults + caption.
/// Used by onboarding AND account settings, so both look and work the same.
class ProfileAvatarEditor extends StatelessWidget {
  final AvatarSelection selection;
  final ValueChanged<AvatarSelection> onChanged;
  final double avatarSize;
  final double availableWidth;
  final double gap;
  final bool showCaption;

  const ProfileAvatarEditor({
    super.key,
    required this.selection,
    required this.onChanged,
    required this.availableWidth,
    this.avatarSize = 150,
    this.gap = 18,
    this.showCaption = true,
  });

  void _onCustomImage(File? image) {
    if (image == null) return;
    FileImage(image).evict(); // drop any stale cached copy of this path
    onChanged(selection.chooseFile(image));
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        AvatarPreview(
          size: avatarSize,
          file: selection.file,
          avatarUrl: selection.file == null ? selection.previewValue : null,
          version: selection.version,
          // Your existing CustomImagePicker handles gallery + crop. It sits
          // invisibly on top of the big avatar and receives the taps.
          tapLayer: Opacity(
            opacity: 0,
            child: CustomImagePicker(
              imageWidth: avatarSize,
              editIconWidth: 30,
              onImageSelected: (image) => _onCustomImage(image),
            ),
          ),
        ),
        SizedBox(height: gap),
        DefaultAvatarPicker(
          selectedId: selection.highlightedDefault,
          availableWidth: availableWidth,
          onSelected: (id) {
            if (selection.highlightedDefault == id) return;
            onChanged(selection.chooseDefault(id));
          },
        ),
        if (showCaption) ...[
          const SizedBox(height: 4),
          Text(
            'Pick one of ours or upload your own',
            style: GoogleFonts.figtree(
              fontSize: 13,
              color: context.colors.text.withValues(alpha: 0.6),
            ),
          ),
        ],
      ],
    );
  }
}