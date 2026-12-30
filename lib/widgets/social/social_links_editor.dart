import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:deer_bookclub_app/services/social_links.dart';
import 'package:deer_bookclub_app/widgets/theme/app_colors.dart';

class SocialLinksEditor extends StatefulWidget {
  final List<String> initialLinks;

  /// links = cleaned, normalized, non-empty. hasInvalid = some row isn't a valid link.
  final void Function(List<String> links, bool hasInvalid) onChanged;

  const SocialLinksEditor({
    super.key,
    required this.initialLinks,
    required this.onChanged,
  });

  @override
  State<SocialLinksEditor> createState() => _SocialLinksEditorState();
}

class _SocialLinksEditorState extends State<SocialLinksEditor> {
  final List<TextEditingController> _controllers = [];

  @override
  void initState() {
    super.initState();
    for (final l in widget.initialLinks) {
      _controllers.add(TextEditingController(text: l));
    }
    if (_controllers.isEmpty) _controllers.add(TextEditingController());
  }

  @override
  void dispose() {
    for (final c in _controllers) {
      c.dispose();
    }
    super.dispose();
  }

  void _emit() {
    final links = <String>[];
    var invalid = false;
    for (final c in _controllers) {
      final t = c.text.trim();
      if (t.isEmpty) continue;
      final n = SocialLinks.normalize(t);
      if (n == null) {
        invalid = true;
      } else if (!links.contains(n)) {
        links.add(n);
      }
    }
    widget.onChanged(links, invalid);
  }

  void _changed() {
    setState(() {});
    _emit();
  }

  void _remove(int i) {
    final c = _controllers.removeAt(i);
    if (_controllers.isEmpty) _controllers.add(TextEditingController());
    setState(() {});
    WidgetsBinding.instance.addPostFrameCallback((_) => c.dispose());
    _emit();
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        for (int i = 0; i < _controllers.length; i++) _row(i),
        TextButton.icon(
          onPressed: () => setState(() => _controllers.add(TextEditingController())),
          icon: Icon(Icons.add, color: context.colors.accent, size: 20),
          label: Text('Add another link',
              style: GoogleFonts.figtree(color: context.colors.accent, fontWeight: FontWeight.w600)),
        ),
      ],
    );
  }

  Widget _row(int i) {
    final c = _controllers[i];
    final text = c.text.trim();
    final normalized = SocialLinks.normalize(text);
    final showError = text.isNotEmpty && normalized == null;
    final info = SocialLinks.info(
      normalized == null ? SocialPlatform.other : SocialLinks.detect(normalized),
    );

    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 48,
            height: 48,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: info.color.withOpacity(0.1),
            ),
            child: Center(child: info.icon(22)),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: TextField(
              controller: c,
              onChanged: (_) => _changed(),
              keyboardType: TextInputType.url,
              autocorrect: false,
              enableSuggestions: false,
              cursorColor: context.colors.accent,
              style: GoogleFonts.figtree(fontSize: 14),
              decoration: InputDecoration(
                isDense: true,
                hintText: 'Paste a WhatsApp, Discord, Instagram... link',
                hintStyle: GoogleFonts.figtree(
                    fontSize: 13, color: context.colors.textFaint),
                errorText: showError ? 'Enter a valid link' : null,
                contentPadding:
                    const EdgeInsets.symmetric(horizontal: 14, vertical: 15),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: BorderSide(color: context.colors.text.withOpacity(0.12)),
                ),
                enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: BorderSide(color: context.colors.text.withOpacity(0.12)),
                ),
                focusedBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: BorderSide(color: context.colors.accent),
                ),
              ),
            ),
          ),
          IconButton(
            onPressed: () => _remove(i),
            icon: Icon(Icons.close_rounded, size: 20, color: context.colors.textFaint),
          ),
        ],
      ),
    );
  }
}