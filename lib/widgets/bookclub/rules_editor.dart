import 'package:flutter/material.dart';
import 'package:deer_bookclub_app/services/bookclub_service.dart';
import 'package:deer_bookclub_app/widgets/Fields/custom_input_field.dart';
import 'package:deer_bookclub_app/widgets/buttons/selectable_chip.dart';
import 'package:deer_bookclub_app/widgets/goodreads/gr_widgets.dart';

/// Editable list of club rules with ready-made ones to tap.
class RulesEditor extends StatefulWidget {
  final List<String> initial;
  final ValueChanged<List<String>> onChanged; // trimmed, without empty ones
  const RulesEditor(
      {super.key, required this.initial, required this.onChanged});

  @override
  State<RulesEditor> createState() => _RulesEditorState();
}

class _RulesEditorState extends State<RulesEditor> {
  static const _ideas = [
    'Be kind and respectful',
    'No spoilers without a warning',
    'It\'s okay to not finish a book',
    'Everyone\'s opinion counts',
  ];

  late final List<TextEditingController> _fields = [
    for (final r in widget.initial) TextEditingController(text: r),
    if (widget.initial.isEmpty) TextEditingController(),
  ];

  @override
  void dispose() {
    for (final c in _fields) {
      c.dispose();
    }
    super.dispose();
  }

  List<String> get _rules =>
      _fields.map((c) => c.text.trim()).where((t) => t.isNotEmpty).toList();

  bool get _full => _fields.length >= BookclubService.maxRules;

  void _changed() {
    setState(() {});
    widget.onChanged(_rules);
  }

  void _add([String text = '']) {
    // fill an empty field before making a new one
    final empty = _fields.where((c) => c.text.trim().isEmpty).firstOrNull;
    if (text.isNotEmpty && empty != null) {
      empty.text = text;
    } else if (!_full) {
      _fields.add(TextEditingController(text: text));
    }
    _changed();
  }

  void _remove(int i) {
    final gone = _fields.removeAt(i);
    WidgetsBinding.instance.addPostFrameCallback((_) => gone.dispose());
    _changed();
  }

  @override
  Widget build(BuildContext context) {
    final used = _rules.toSet();
    final ideas = _ideas.where((r) => !used.contains(r)).toList();
    final hasRoom = !_full || _fields.any((c) => c.text.trim().isEmpty);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        for (var i = 0; i < _fields.length; i++)
          Padding(
            key: ObjectKey(_fields[i]),
            padding: const EdgeInsets.only(bottom: 10),
            child: PlainInputField(
              placeholder: 'Rule ${i + 1}',
              controller: _fields[i],
              maxLength: BookclubService.ruleMaxLength,
              onChanged: (_) => _changed(),
              onClose: () => _remove(i),
            ),
          ),
        if (!_full)
          TextLink('+ Add a rule', center: false, onTap: _add)
        else
          const SizedBox(height: 6),
        if (ideas.isNotEmpty && hasRoom) ...[
          const SizedBox(height: 10),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final r in ideas)
                SelectableChip(
                  label: r,
                  height: 38,
                  horizontalPadding: 14,
                  selected: false,
                  accent: true,
                  onTap: () => _add(r),
                ),
            ],
          ),
        ],
      ],
    );
  }
}
