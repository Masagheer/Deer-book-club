import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:deer_bookclub_app/models/goodreads_book.dart';
import 'package:deer_bookclub_app/screens/Auth/auth_widgets.dart'; // AuthTextField
import 'package:deer_bookclub_app/services/goodreads/goodreads_import_controller.dart';
import 'package:deer_bookclub_app/services/network_guard.dart';
import 'package:deer_bookclub_app/widgets/Fields/field_label.dart';
import 'package:deer_bookclub_app/widgets/buttons/animated_gradient_button.dart';
import 'package:deer_bookclub_app/widgets/buttons/pressable_text_button.dart';
import 'package:deer_bookclub_app/widgets/buttons/selectable_chip.dart';
import 'package:deer_bookclub_app/widgets/goodreads/gr_widgets.dart';
import 'package:deer_bookclub_app/widgets/popups/bottom_sheet_popup.dart';
import 'package:deer_bookclub_app/widgets/theme/brand_colors.dart';

/// Screen G — "Your reading shelf": review before anything is added.
class GoodreadsShelfPage extends StatefulWidget {
  const GoodreadsShelfPage({super.key});

  @override
  State<GoodreadsShelfPage> createState() => _GoodreadsShelfPageState();
}

class _GoodreadsShelfPageState extends State<GoodreadsShelfPage> {
  final _ctrl = GoodreadsImportController.instance;
  final _search = TextEditingController();
  final _searchFocus = FocusNode();

  ShelfFilter _filter = ShelfFilter.all;
  bool _adding = false;

  @override
  void initState() {
    super.initState();
    _ctrl.restoreDraft(); // no-op when the import is already in memory
  }

  @override
  void dispose() {
    _search.dispose();
    _searchFocus.dispose();
    super.dispose();
  }

  Future<void> _add() async {
    if (_adding || _ctrl.selectedCount == 0) return;
    FocusScope.of(context).unfocus();

    final online = await NetworkGuard.ensureOnline(
      context,
      message: 'You\'re not connected to the internet.',
    );
    if (!online || !mounted) return;

    setState(() => _adding = true);
    try {
      await _ctrl.saveSelected();
      if (!mounted) return;
      SuccessBottomSheetPopup(
        context,
        title: 'Books added',
        paragraph:
            '${_ctrl.savedCount} books are now part of your Deer Bookclub library.',
        buttonText: 'Done',
        showCloseButton: true,
        dismissOnOutsideTap: true,
        onPressed: () => finishOnboarding(context),
      );
    } on GoodreadsImportError catch (e) {
      if (!mounted) return;
      SuccessBottomSheetPopup(
        context,
        icon: Icons.priority_high_rounded,
        title: 'Some books weren\'t added',
        paragraph: e.message,
        buttonText: 'Try again',
        showCloseButton: true,
        onPressed: () {
          Navigator.pop(context); // the popup
          _add();
        },
        secondaryButtonText: 'Review later',
        onSecondaryPressed: () => finishOnboarding(context),
      );
    } finally {
      if (mounted) setState(() => _adding = false);
    }
  }

  Widget _summary() {
    final c = _ctrl;
    return TintCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            '${c.discoveredCount} discovered · ${c.eligibleCount} eligible',
            style: GoogleFonts.breeSerif(fontSize: 19),
          ),
          const SizedBox(height: 4),
          Text(
            '${c.countStatus(ImportStatus.read)} Read  ·  ${c.countStatus(ImportStatus.reading)} Reading  ·  ${c.countStatus(ImportStatus.dnf)} Did Not Finish',
            style: GoogleFonts.figtree(fontSize: 12.5, color: const Color(0xFF6E6E6E)),
          ),
          const SizedBox(height: 4),
          Text(
            c.reviewCount > 0
                ? 'Want to Read is excluded  ·  ${c.reviewCount} need your review'
                : 'Want to Read is excluded.',
            style: GoogleFonts.figtree(fontSize: 12.5, color: kHintGrey),
          ),
        ],
      ),
    );
  }

  Widget _filters() {
    final items = <(ShelfFilter, String)>[
      (ShelfFilter.all, 'All'),
      (ShelfFilter.read, 'Read'),
      (ShelfFilter.reading, 'Reading'),
      (ShelfFilter.dnf, 'Did Not Finish'),
      if (_ctrl.reviewCount > 0) (ShelfFilter.review, 'Needs review'),
    ];
    return SizedBox(
      height: 44,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        clipBehavior: Clip.none,
        itemCount: items.length,
        separatorBuilder: (_, __) => const SizedBox(width: 8),
        itemBuilder: (_, i) {
          final (f, label) = items[i];
          return SelectableChip(
            label: '$label (${_ctrl.countFor(f)})',
            height: 40,
            horizontalPadding: 16,
            selected: _filter == f,
            onTap: () => setState(() => _filter = f),
          );
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final width = MediaQuery.sizeOf(context).width;
    final tileW = (width - 44 - 24) / 3;

    return Scaffold(
      backgroundColor: Colors.white,
      body: Stack(
        children: [
          SafeArea(
            child: ListenableBuilder(
              listenable: _ctrl,
              builder: (context, _) {
                final list = _ctrl.filtered(_filter, _search.text);

                return Column(
                  children: [
                    Expanded(
                      child: CustomScrollView(
                        physics: const ClampingScrollPhysics(),
                        keyboardDismissBehavior:
                            ScrollViewKeyboardDismissBehavior.onDrag,
                        slivers: [
                          SliverPadding(
                            padding: const EdgeInsets.fromLTRB(22, kHeaderClear + 8, 22, 0),
                            sliver: SliverToBoxAdapter(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  const Eyebrow('Reading history / Review'),
                                  const SizedBox(height: 6),
                                  const PageTitle('Your reading shelf'),
                                  const SizedBox(height: 8),
                                  const PageSubtitle(
                                      'Review your matches before adding them to your library.'),
                                  const SizedBox(height: 16),
                                  _summary(),
                                  const SizedBox(height: 14),
                                  AuthTextField(
                                    label: 'Search',
                                    hint: 'Search a title or author',
                                    controller: _search,
                                    focusNode: _searchFocus,
                                    verticalPadding: 13,
                                    textInputAction: TextInputAction.search,
                                    onChanged: (_) => setState(() {}),
                                  ),
                                  const SizedBox(height: 12),
                                  _filters(),
                                  const SizedBox(height: 14),
                                  Row(
                                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                    children: [
                                      const Eyebrow('Review copies'),
                                      Text('${_ctrl.selectedCount} selected',
                                          style: GoogleFonts.figtree(
                                              fontSize: 12.5, color: kHintGrey)),
                                    ],
                                  ),
                                  const SizedBox(height: 10),
                                ],
                              ),
                            ),
                          ),
                          if (list.isEmpty)
                            SliverToBoxAdapter(
                              child: Padding(
                                padding: const EdgeInsets.symmetric(vertical: 40),
                                child: Center(
                                  child: Text('No books match.',
                                      style: GoogleFonts.figtree(color: kHintGrey)),
                                ),
                              ),
                            )
                          else
                            SliverPadding(
                              padding: const EdgeInsets.symmetric(horizontal: 22),
                              sliver: SliverGrid.builder(
                                gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                                  crossAxisCount: 3,
                                  crossAxisSpacing: 12,
                                  mainAxisSpacing: 10,
                                  mainAxisExtent: tileW * 1.45 + 104,
                                ),
                                itemCount: list.length,
                                itemBuilder: (_, i) {
                                  final b = list[i];
                                  return ImportedBookTile(
                                    key: ValueKey(b.sourceId),
                                    book: b,
                                    onToggle: () => _ctrl.toggle(b),
                                    onEdit: () => showEditBookSheet(context, b),
                                  );
                                },
                              ),
                            ),
                          if (_ctrl.duplicateCount > 0)
                            SliverPadding(
                              padding: const EdgeInsets.fromLTRB(22, 8, 22, 16),
                              sliver: SliverToBoxAdapter(
                                child: TintCard(
                                  plain: true,
                                  padding: const EdgeInsets.symmetric(
                                      horizontal: 14, vertical: 4),
                                  child: Row(
                                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                    children: [
                                      Text('${_ctrl.duplicateCount} already in your library',
                                          style: GoogleFonts.figtree(fontSize: 13)),
                                      TextLink('View details',
                                          center: false,
                                          onTap: () => _showDuplicates(context)),
                                    ],
                                  ),
                                ),
                              ),
                            )
                          else
                            const SliverToBoxAdapter(child: SizedBox(height: 16)),
                        ],
                      ),
                    ),
                    Padding(
                      padding: const EdgeInsets.fromLTRB(22, 4, 22, 14),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          AnimatedGradientButton(
                            label: 'Add selected books to my library',
                            loading: _adding,
                            enabled: _ctrl.selectedCount > 0,
                            onPressed: _add,
                          ),
                          PressableTextButton(
                            label: 'Review later',
                            onPressed: _adding ? null : () => finishOnboarding(context),
                          ),
                        ],
                      ),
                    ),
                  ],
                );
              },
            ),
          ),
          goodreadsHeader(
            onBack: () => Navigator.pop(context),
            onSkip: _adding ? null : () => finishOnboarding(context),
          ),
        ],
      ),
    );
  }

  void _showDuplicates(BuildContext context) {
    final dupes = _ctrl.books.where((b) => b.duplicate && !b.removed).toList();
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(26)),
      ),
      builder: (ctx) => Padding(
        padding: const EdgeInsets.fromLTRB(22, 14, 22, 20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Center(
              child: Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: const Color(0xFFDADDE1),
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            ),
            const SizedBox(height: 18),
            const PageTitle('Already in your library'),
            const SizedBox(height: 8),
            const PageSubtitle(
                'These books are skipped. Nothing you already have is overwritten.'),
            const SizedBox(height: 14),
            Flexible(
              child: ListView(
                shrinkWrap: true,
                children: [
                  for (final b in dupes)
                    Padding(
                      padding: const EdgeInsets.symmetric(vertical: 6),
                      child: Text('${b.title}  ·  ${b.author}',
                          style: GoogleFonts.figtree(fontSize: 14)),
                    ),
                ],
              ),
            ),
            const SizedBox(height: 14),
            AnimatedGradientButton(
              label: 'Back to shelf',
              onPressed: () => Navigator.pop(ctx),
            ),
          ],
        ),
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────
// One book on the shelf
// ─────────────────────────────────────────────────────────────────────────
class ImportedBookTile extends StatelessWidget {
  final GoodreadsBook book;
  final VoidCallback onToggle;
  final VoidCallback onEdit;

  const ImportedBookTile({
    super.key,
    required this.book,
    required this.onToggle,
    required this.onEdit,
  });

  static const _palette = [
    Color(0xFFDCD0F0),
    Color(0xFFFBE3A2),
    Color(0xFFCADFF2),
    Color(0xFFF7C6CF),
    Color(0xFFD5E8D0),
  ];

  Widget _placeholder() {
    final color = _palette[book.title.hashCode.abs() % _palette.length];
    return Container(
      color: color,
      padding: const EdgeInsets.all(8),
      alignment: Alignment.center,
      child: Container(
        decoration: BoxDecoration(
          border: Border.all(color: Colors.black.withValues(alpha: 0.35)),
        ),
        padding: const EdgeInsets.all(6),
        alignment: Alignment.center,
        child: Text(
          book.title,
          maxLines: 5,
          overflow: TextOverflow.ellipsis,
          textAlign: TextAlign.center,
          style: GoogleFonts.breeSerif(fontSize: 12.5, height: 1.15),
        ),
      ),
    );
  }

  Widget _cover() {
    final url = book.coverUrl;
    if (url == null) return _placeholder();
    return Image.network(
      url,
      fit: BoxFit.cover,
      cacheWidth: 360,
      errorBuilder: (_, __, ___) => _placeholder(),
      frameBuilder: (context, child, frame, sync) => AnimatedOpacity(
        opacity: (frame == null && !sync) ? 0 : 1,
        duration: const Duration(milliseconds: 250),
        child: child,
      ),
    );
  }

  ({String label, Color bg, Color fg}) _pill() {
    if (book.duplicate) {
      return (label: 'In your library', bg: kSoftGrey, fg: kHintGrey);
    }
    return switch (book.status) {
      ImportStatus.read =>
        (label: 'Read', bg: kPinkTint, fg: kBrandPink),
      ImportStatus.reading =>
        (label: 'Reading', bg: const Color(0xFFE6DDF5), fg: const Color(0xFF5B3E8A)),
      ImportStatus.dnf => (
          label: 'Did Not Finish',
          bg: const Color(0xFFD9E8F5),
          fg: const Color(0xFF2F5F8A)
        ),
      null => (
          label: 'Choose status',
          bg: const Color(0xFFFFF1D6),
          fg: const Color(0xFF9A6A00)
        ),
    };
  }

  @override
  Widget build(BuildContext context) {
    final pill = _pill();
    final canSelect = !book.duplicate && book.status != null;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Expanded(
          child: GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: canSelect ? onToggle : onEdit,
            child: AnimatedOpacity(
              opacity: book.duplicate ? 0.55 : 1,
              duration: const Duration(milliseconds: 200),
              child: Stack(
                fit: StackFit.expand,
                children: [
                  ClipRRect(
                    borderRadius: BorderRadius.circular(8),
                    child: _cover(),
                  ),
                  if (canSelect)
                    Positioned(
                      top: 6,
                      right: 6,
                      child: AnimatedContainer(
                        duration: const Duration(milliseconds: 180),
                        width: 28,
                        height: 28,
                        decoration: BoxDecoration(
                          color: book.selected ? Colors.white : Colors.white70,
                          borderRadius: BorderRadius.circular(8),
                          border: Border.all(
                            color: book.selected ? kBrandPink : kFieldBorder,
                            width: 1.4,
                          ),
                        ),
                        child: AnimatedScale(
                          scale: book.selected ? 1 : 0,
                          duration: const Duration(milliseconds: 160),
                          curve: Curves.easeOutBack,
                          child: const Icon(Icons.check_rounded,
                              size: 18, color: kBrandPink),
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ),
        ),
        const SizedBox(height: 6),
        Center(
          child: StatusPill(label: pill.label, background: pill.bg, foreground: pill.fg),
        ),
        const SizedBox(height: 4),
        Text(
          book.author,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          textAlign: TextAlign.center,
          style: GoogleFonts.figtree(fontSize: 12, color: const Color(0xFF6E6E6E)),
        ),
        TextLink(book.status == null ? 'Choose status' : 'Edit book', onTap: onEdit),
      ],
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────
// Edit / remove a book
// ─────────────────────────────────────────────────────────────────────────
Future<void> showEditBookSheet(BuildContext context, GoodreadsBook book) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    backgroundColor: Colors.white,
    barrierColor: Colors.black.withValues(alpha: 0.35),
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(26)),
    ),
    builder: (_) => _EditBookSheet(book: book),
  );
}

class _EditBookSheet extends StatefulWidget {
  final GoodreadsBook book;
  const _EditBookSheet({required this.book});

  @override
  State<_EditBookSheet> createState() => _EditBookSheetState();
}

class _EditBookSheetState extends State<_EditBookSheet> {
  late ImportStatus? _status = widget.book.status;

  String get _meta {
    final b = widget.book;
    final parts = <String>[
      if (b.rating != null) '★ ${b.rating!.toStringAsFixed(b.rating! % 1 == 0 ? 0 : 1)}',
      if (b.dateRead != null) 'Read ${prettyDate(b.dateRead)}',
      if (b.pages != null) '${b.pages} pages',
    ];
    return parts.isEmpty ? 'No rating, date or page count in your export.' : parts.join('  ·  ');
  }

  Future<void> _remove() async {
    final ok = await showModalBottomSheet<bool>(
      context: context,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(26)),
      ),
      builder: (ctx) => Padding(
        padding: const EdgeInsets.fromLTRB(22, 22, 22, 20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text('Remove this book?', style: GoogleFonts.breeSerif(fontSize: 22)),
            const SizedBox(height: 8),
            Text(
              'It won\'t be added to your library. Your Goodreads account isn\'t affected.',
              textAlign: TextAlign.center,
              style: GoogleFonts.figtree(fontSize: 14, color: const Color(0xFF6E6E6E)),
            ),
            const SizedBox(height: 18),
            AnimatedGradientButton(
                label: 'Remove book', onPressed: () => Navigator.pop(ctx, true)),
            PressableTextButton(label: 'Keep book', onPressed: () => Navigator.pop(ctx, false)),
          ],
        ),
      ),
    );
    if (ok == true && mounted) {
      GoodreadsImportController.instance.remove(widget.book);
      Navigator.pop(context);
    }
  }

  @override
  Widget build(BuildContext context) {
    final b = widget.book;
    final changed = _status != b.status;

    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(22, 14, 22, 20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Center(
              child: Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: const Color(0xFFDADDE1),
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            ),
            const SizedBox(height: 18),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                SizedBox(
                  width: 72,
                  height: 104,
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(8),
                    child: b.coverUrl != null
                        ? Image.network(b.coverUrl!, fit: BoxFit.cover,
                            errorBuilder: (_, __, ___) => Container(color: kPinkTint))
                        : Container(color: kPinkTint),
                  ),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(b.title, style: GoogleFonts.breeSerif(fontSize: 19, height: 1.15)),
                      const SizedBox(height: 4),
                      Text(b.author,
                          style: GoogleFonts.figtree(fontSize: 14, color: const Color(0xFF6E6E6E))),
                      if (b.series != null)
                        Text(
                            '${b.series}${b.seriesNumber != null ? ' #${b.seriesNumber}' : ''}',
                            style: GoogleFonts.figtree(fontSize: 12.5, color: kHintGrey)),
                      const SizedBox(height: 8),
                      Text(_meta,
                          style: GoogleFonts.figtree(fontSize: 12.5, color: kHintGrey)),
                    ],
                  ),
                ),
              ],
            ),
            if (b.reviewReason != null) ...[
              const SizedBox(height: 14),
              TintCard(
                padding: const EdgeInsets.all(12),
                child: Text(
                  '${b.reviewReason} Pick the right status to include it.',
                  style: GoogleFonts.figtree(fontSize: 13, height: 1.35),
                ),
              ),
            ],
            const SizedBox(height: 18),
            const FieldLabel('Reading status'),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final s in ImportStatus.values)
                  SelectableChip(
                    label: s.label,
                    height: 42,
                    selected: _status == s,
                    onTap: () => setState(() => _status = s),
                  ),
              ],
            ),
            const SizedBox(height: 20),
            AnimatedGradientButton(
              label: 'Save changes',
              enabled: _status != null && changed,
              onPressed: () {
                GoodreadsImportController.instance.setStatus(b, _status!);
                Navigator.pop(context);
              },
            ),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                PressableTextButton(label: 'Cancel', onPressed: () => Navigator.pop(context)),
                TextLink('Remove from import', center: false, onTap: _remove),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
