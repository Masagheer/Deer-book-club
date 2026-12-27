import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:deer_bookclub_app/models/discovery_options.dart';
import 'package:deer_bookclub_app/widgets/Fields/field_label.dart';
import 'package:deer_bookclub_app/widgets/common/tap_target.dart';
import 'package:deer_bookclub_app/widgets/theme/brand_colors.dart';

/// Dropdown-looking field that opens a searchable list in a bottom sheet.
class SelectField extends StatelessWidget {
  final String label;
  final String sheetTitle;
  final String sheetSubtitle;
  final List<PickOption> options;
  final String? value;
  final ValueChanged<String?> onChanged;

  const SelectField({
    super.key,
    required this.label,
    required this.sheetTitle,
    required this.sheetSubtitle,
    required this.options,
    required this.value,
    required this.onChanged,
  });

  Future<void> _open(BuildContext context) async {
    FocusScope.of(context).unfocus();
    final picked = await showModalBottomSheet<PickOption>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: Colors.white,
      clipBehavior: Clip.antiAlias,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(26)),
      ),
      builder: (_) => _OptionSheet(
        title: sheetTitle,
        subtitle: sheetSubtitle,
        options: options,
        value: value,
      ),
    );
    if (picked != null) onChanged(picked.id);
  }

  @override
  Widget build(BuildContext context) {
    final current = options.where((o) => o.id == value).firstOrNull;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        FieldLabel(label),
        const SizedBox(height: 8),
        GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: () => _open(context),
          child: Container(
            height: 50,
            padding: const EdgeInsets.symmetric(horizontal: 16),
            decoration: BoxDecoration(
              color: kPaleGrey,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: kFieldBorder, width: 1.1),
            ),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    current?.label ?? 'Choose',
                    style: GoogleFonts.figtree(
                        fontSize: 15,
                        color: current == null ? kHintGrey : Colors.black),
                  ),
                ),
                const Icon(Icons.keyboard_arrow_down_rounded,
                    color: kBrandPink),
              ],
            ),
          ),
        ),
        if (current?.hint != null) ...[
          const SizedBox(height: 6),
          Text(current!.hint!,
              style: GoogleFonts.figtree(fontSize: 12.5, color: kHintGrey)),
        ],
      ],
    );
  }
}

class _OptionSheet extends StatefulWidget {
  final String title;
  final String subtitle;
  final List<PickOption> options;
  final String? value;
  const _OptionSheet({
    required this.title,
    required this.subtitle,
    required this.options,
    required this.value,
  });

  @override
  State<_OptionSheet> createState() => _OptionSheetState();
}

class _OptionSheetState extends State<_OptionSheet> {
  String _query = '';

  @override
  Widget build(BuildContext context) {
    final q = _query.trim().toLowerCase();
    final shown = widget.options
        .where((o) => o.label.toLowerCase().contains(q))
        .toList();

    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
      child: FractionallySizedBox(
        heightFactor: 0.8,
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(22, 18, 12, 0),
              child: Row(
                children: [
                  Expanded(
                    child: Text(widget.title,
                        style: GoogleFonts.breeSerif(fontSize: 24)),
                  ),
                  TapTarget(
                    onTap: () => Navigator.pop(context),
                    child: const Icon(Icons.close_rounded, color: kBrandPink),
                  ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(22, 0, 22, 14),
              child: Align(
                alignment: Alignment.centerLeft,
                child: Text(widget.subtitle,
                    style: GoogleFonts.figtree(
                        fontSize: 14.5, color: const Color(0xFF7C7C7C))),
              ),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 22),
              child: TextField(
                onChanged: (v) => setState(() => _query = v),
                cursorColor: kBrandPink,
                style: GoogleFonts.figtree(fontSize: 15),
                decoration: InputDecoration(
                  isDense: true,
                  hintText: 'Search',
                  hintStyle: GoogleFonts.figtree(color: kHintGrey),
                  prefixIcon: const Icon(Icons.search_rounded, color: kHintGrey),
                  filled: true,
                  fillColor: kPaleGrey,
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: BorderSide.none,
                  ),
                ),
              ),
            ),
            const SizedBox(height: 8),
            Expanded(
              child: shown.isEmpty
                  ? Center(
                      child: Text('Nothing matches "$_query".',
                          style: GoogleFonts.figtree(color: kHintGrey)))
                  : ListView.builder(
                      keyboardDismissBehavior:
                          ScrollViewKeyboardDismissBehavior.onDrag,
                      padding: const EdgeInsets.fromLTRB(22, 4, 22, 24),
                      itemCount: shown.length,
                      itemBuilder: (context, i) => _row(shown[i]),
                    ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _row(PickOption o) {
    final on = o.id == widget.value;
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: () => Navigator.pop(context, o),
      child: Container(
        margin: const EdgeInsets.only(bottom: 6),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
        decoration: BoxDecoration(
          color: on ? kPinkTint : kPaleGrey,
          borderRadius: BorderRadius.circular(12),
        ),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(o.label,
                      style: GoogleFonts.figtree(
                          fontSize: 15, fontWeight: FontWeight.w600)),
                  if (o.hint != null)
                    Text(o.hint!,
                        style: GoogleFonts.figtree(
                            fontSize: 13, color: const Color(0xFF7C7C7C))),
                ],
              ),
            ),
            if (on) const Icon(Icons.check_rounded, color: kBrandPink, size: 20),
          ],
        ),
      ),
    );
  }
}
