import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import 'package:deer_bookclub_app/services/social_links.dart';
import 'package:deer_bookclub_app/services/social_links_service.dart';

class _C {
  _C._();
  static const cream = Color(0xFFFFFAF6);
  static const blush = Color(0xFFFDD1D1);
  static const blushSoft = Color(0xFFFFF1F1);
  static const primary = Color(0xFFC52C4F);
  static const ink = Color(0xFF2B1D22);
  static const ink600 = Color(0xFF6F6166);
  static const grey = Color(0xFFA2A2A2);
  static const error = Color(0xFFB3261E);
}

// ================================================================
// BADGE
// ================================================================

class SocialBadge extends StatelessWidget {
  final SocialInfo info;
  final double size;
  const SocialBadge({super.key, required this.info, this.size = 30});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: info.tile,
        borderRadius: BorderRadius.circular(size / 3),
      ),
      child: info.icon(size * 0.5),
    );
  }
}

// ================================================================
// ENTRY CARD (on the details page)
// ================================================================

class SocialEntryCard extends StatelessWidget {
  final List<SocialLink> links;
  final VoidCallback onTap;
  const SocialEntryCard({super.key, required this.links, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final has = links.isNotEmpty;
    final count = '${links.length} ${links.length == 1 ? 'link' : 'links'}';

    return Material(
      color: _C.cream,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(10),
        side: const BorderSide(color: _C.blush),
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(10),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 11),
          child: Row(
            children: [
              if (has)
                for (final l in links.take(2)) ...[
                  SocialBadge(info: l.info),
                  const SizedBox(width: 10),
                ]
              else ...[
                SocialBadge(info: SocialLinks.info(SocialPlatform.other)),
                const SizedBox(width: 10),
              ],
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Social media',
                        style: GoogleFonts.figtree(
                            fontSize: 16,
                            fontWeight: FontWeight.w600,
                            color: _C.ink)),
                    Text(has ? count : 'No links yet',
                        style: GoogleFonts.figtree(fontSize: 13, color: _C.ink600)),
                  ],
                ),
              ),
              Text(has ? 'View all links' : 'View socials',
                  style: GoogleFonts.figtree(fontSize: 13, color: _C.primary)),
              const SizedBox(width: 3),
              const Icon(Icons.chevron_right_rounded, size: 16, color: _C.primary),
            ],
          ),
        ),
      ),
    );
  }
}

// ================================================================
// SHARED PIECES
// ================================================================

class _LinkTitles extends StatelessWidget {
  final SocialLink link;
  const _LinkTitles(this.link);

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(link.title,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: GoogleFonts.figtree(
                fontSize: 14, fontWeight: FontWeight.w600, color: _C.ink)),
        if (link.subtitle != null)
          Text(link.subtitle!,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: GoogleFonts.figtree(fontSize: 12, color: _C.ink600)),
      ],
    );
  }
}

class _LinkTile extends StatelessWidget {
  final SocialLink link;
  final VoidCallback onTap;
  const _LinkTile({required this.link, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 10),
        child: Row(
          children: [
            SocialBadge(info: link.info, size: 34),
            const SizedBox(width: 12),
            Expanded(child: _LinkTitles(link)),
            const SizedBox(width: 8),
            const Icon(Icons.open_in_new_rounded, size: 18, color: _C.primary),
          ],
        ),
      ),
    );
  }
}

/// One link in a bordered card, with an edit button. Used where the links fill
/// a whole page instead of the popup.
class SocialLinkCard extends StatelessWidget {
  final SocialLink link;
  final VoidCallback onEdit;
  const SocialLinkCard({super.key, required this.link, required this.onEdit});

  @override
  Widget build(BuildContext context) {
    return Material(
      color: _C.cream,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(14),
        side: const BorderSide(color: _C.blush),
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(14),
        onTap: onEdit,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          child: Row(
            children: [
              SocialBadge(info: link.info, size: 38),
              const SizedBox(width: 12),
              Expanded(child: _LinkTitles(link)),
              const SizedBox(width: 8),
              Text('Edit',
                  style: GoogleFonts.figtree(
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                      color: _C.primary)),
            ],
          ),
        ),
      ),
    );
  }
}

class _PrimaryBtn extends StatelessWidget {
  final String label;
  final VoidCallback? onPressed;
  final bool enabled;
  const _PrimaryBtn({
    super.key,
    required this.label,
    required this.onPressed,
    this.enabled = true,
  });

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: double.infinity,
      height: 50,
      child: FilledButton(
        onPressed: enabled ? onPressed : null,
        style: FilledButton.styleFrom(
          backgroundColor: _C.primary,
          disabledBackgroundColor: _C.blush,
          foregroundColor: Colors.white,
          disabledForegroundColor: Colors.white,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
        ),
        child: Text(label,
            style: GoogleFonts.figtree(fontSize: 15, fontWeight: FontWeight.w600)),
      ),
    );
  }
}

class _OutlineBtn extends StatelessWidget {
  final String label;
  final VoidCallback onPressed;
  const _OutlineBtn(this.label, this.onPressed, {super.key});

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: double.infinity,
      height: 50,
      child: OutlinedButton(
        onPressed: onPressed,
        style: OutlinedButton.styleFrom(
          foregroundColor: _C.ink,
          side: const BorderSide(color: Color(0xFFE2DADD)),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
        ),
        child: Text(label,
            style: GoogleFonts.figtree(fontSize: 15, fontWeight: FontWeight.w600)),
      ),
    );
  }
}

// ================================================================
// "CONNECT WITH US" SHEET (members see it, owner/admin can manage)
// ================================================================

///
/// By default it opens on the list of links. To change ONE link from another
/// page, pass [pick] (choose a platform), [add] (form for that platform) or
/// [edit] (form for that link): the popup then closes itself after saving.
Future<void> showSocialSheet(
  BuildContext context, {
  bool pick = false,
  SocialPlatform? add,
  SocialLink? edit,
  required String bookclubId,
  required String bookclubName,
  required List<SocialLink> initial,
  required bool canManage,
  ValueChanged<List<SocialLink>>? onChanged,
}) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    constraints: const BoxConstraints(maxWidth: 520),
    builder: (_) => _SocialSheet(
      pick: pick,
      add: add,
      edit: edit,
      bookclubId: bookclubId,
      bookclubName: bookclubName,
      initial: initial,
      canManage: canManage,
      onChanged: onChanged,
    ),
  );
}

enum _Mode { view, manage, pick, form, confirmDelete }

class _SocialSheet extends StatefulWidget {
  final bool pick;
  final SocialPlatform? add;
  final SocialLink? edit;
  final String bookclubId;
  final String bookclubName;
  final List<SocialLink> initial;
  final bool canManage;
  final ValueChanged<List<SocialLink>>? onChanged;

  const _SocialSheet({
    this.pick = false,
    this.add,
    this.edit,
    required this.bookclubId,
    required this.bookclubName,
    required this.initial,
    required this.canManage,
    this.onChanged,
  });

  @override
  State<_SocialSheet> createState() => _SocialSheetState();
}

class _SocialSheetState extends State<_SocialSheet> {
  static const _platforms = [
    SocialPlatform.instagram, SocialPlatform.discord, SocialPlatform.tiktok,
    SocialPlatform.goodreads, SocialPlatform.facebook, SocialPlatform.x,
    SocialPlatform.youtube, SocialPlatform.whatsapp, SocialPlatform.telegram,
    SocialPlatform.other,
  ];

  static const _anim = Duration(milliseconds: 260);
  static const _curve = Curves.easeOutCubic;

  late List<SocialLink> _links = widget.initial;
  _Mode _mode = _Mode.view;

  String? _banner;
  bool _bannerError = false;
  bool _busy = false;

  SocialLink? _editing;      // null while adding
  SocialPlatform? _picked;   // platform chosen while adding
  bool _urlTouched = false;

  final _label = TextEditingController();
  final _url = TextEditingController();

  @override
  void initState() {
    super.initState();
    if (widget.pick) _mode = _Mode.pick;
    if (widget.add != null) _startAdd(widget.add!);
    if (widget.edit != null) _startEdit(widget.edit!);
    _refresh();
  }

  /// Opened for one change only: close instead of showing the list.
  bool get _single => widget.pick || widget.add != null || widget.edit != null;

  void _leaveForm() {
    if (_editing != null) {
      _single ? Navigator.pop(context) : _go(_Mode.manage);
    } else {
      widget.add != null ? Navigator.pop(context) : _go(_Mode.pick);
    }
  }

  @override
  void dispose() {
    _label.dispose();
    _url.dispose();
    super.dispose();
  }

  Future<void> _refresh() async {
    try {
      final fresh = await SocialLinksService.load(widget.bookclubId);
      if (!mounted) return;
      setState(() => _links = fresh);
      widget.onChanged?.call(fresh);
    } catch (e) {
      debugPrint('SOCIAL LINKS LOAD ERROR: $e'); // offline: keep what we have
    }
  }

  void _go(_Mode m, {bool keepBanner = false}) {
    setState(() {
      _mode = m;
      if (!keepBanner) _banner = null;
    });
  }

  Future<void> _run(Future<void> Function() action, String banner, _Mode next) async {
    if (_busy) return;
    setState(() => _busy = true);
    try {
      await action();
      final fresh = await SocialLinksService.load(widget.bookclubId);
      if (!mounted) return;
      if (_single) {
        widget.onChanged?.call(fresh);
        Navigator.pop(context);
        return;
      }
      setState(() {
        _links = fresh;
        _banner = banner;
        _bannerError = false;
        _mode = next;
        _busy = false;
      });
      widget.onChanged?.call(fresh);
    } catch (e) {
      debugPrint('SOCIAL LINKS ERROR: $e');
      if (!mounted) return;
      setState(() {
        _busy = false;
        _banner = 'Could not save. Check your connection and that you are an owner or admin.';
        _bannerError = true;
      });
    }
  }

  String _say(String url, String verb) {
    final p = SocialLinks.detect(url);
    return p == SocialPlatform.other
        ? 'Link $verb'
        : '${SocialLinks.info(p).label} link $verb';
  }

  int _nextPosition() =>
      _links.isEmpty ? 0 : _links.fold<int>(0, (m, l) => l.position > m ? l.position : m) + 1;

  Future<void> _open(SocialLink l) async {
    final ok = await SocialLinks.open(l.url);
    if (!ok && mounted) {
      setState(() {
        _banner = 'Could not open the link.';
        _bannerError = true;
      });
    }
  }

  void _move(int i, int delta) {
    final j = i + delta;
    if (j < 0 || j >= _links.length) return;
    final ids = _links.map((l) => l.id).toList();
    final moved = ids.removeAt(i);
    ids.insert(j, moved);
    _run(() => SocialLinksService.reorder(widget.bookclubId, ids),
        'Link order updated', _Mode.manage);
  }

  void _startAdd(SocialPlatform p) {
    _editing = null;
    _picked = p;
    _urlTouched = false;
    _label.clear();
    _url.text = SocialLinks.info(p).baseUrl;
    _url.selection = TextSelection.collapsed(offset: _url.text.length);
    _go(_Mode.form);
  }

  void _startEdit(SocialLink l) {
    _editing = l;
    _picked = null;
    _urlTouched = false;
    _label.text = l.label ?? '';
    _url.text = l.url;
    _go(_Mode.form);
  }

  String? _validateUrl(String text) {
    final n = SocialLinks.normalize(text);
    if (n == null) return 'Enter a complete URL starting with https:// or http://.';
    final picked = _picked;
    if (picked != null && picked != SocialPlatform.other) {
      if (SocialLinks.detect(n) != picked) {
        return 'This doesn\'t look like a ${SocialLinks.info(picked).label} link.';
      }
      final path = Uri.parse(n).path;
      if (path.isEmpty || path == '/') {
        return 'Add your account or group to the end of the link.';
      }
    }
    return null;
  }

  Future<void> _save() async {
    if (_validateUrl(_url.text) != null) return;
    final url = SocialLinks.normalize(_url.text)!;
    final label = _label.text;
    final editing = _editing;

    if (editing == null) {
      await _run(
        () => SocialLinksService.add(widget.bookclubId,
            url: url, label: label, position: _nextPosition()),
        _say(url, 'added'),
        _Mode.manage,
      );
    } else {
      await _run(
        () => SocialLinksService.update(editing.id, url: url, label: label),
        _say(url, 'updated'),
        _Mode.manage,
      );
    }
  }

  // ---------------- build ----------------

  @override
  Widget build(BuildContext context) {
    final media = MediaQuery.of(context);
    return Padding(
      padding: EdgeInsets.only(bottom: media.viewInsets.bottom),
      child: Container(
        constraints: BoxConstraints(maxHeight: media.size.height * 0.85),
        decoration: const BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
        ),
        child: SafeArea(
          left: false,
          right: false,
          top: false,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(24, 22, 24, 16),
            child: AnimatedSize(
              duration: const Duration(milliseconds: 240),
              curve: _curve,
              alignment: Alignment.topCenter,
              child: _body(),
            ),
          ),
        ),
      ),
    );
  }

  Widget _body() {
    switch (_mode) {
      case _Mode.view:
      case _Mode.manage:
        return _listBody(); // same widget for both, so it animates between them
      case _Mode.pick:
        return KeyedSubtree(key: const ValueKey('pick'), child: _pickBody());
      case _Mode.form:
        return KeyedSubtree(key: const ValueKey('form'), child: _formBody());
      case _Mode.confirmDelete:
        return KeyedSubtree(key: const ValueKey('delete'), child: _deleteBody());
    }
  }

  Widget _header(String title, String subtitle, {VoidCallback? onBack}) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            if (onBack != null)
              GestureDetector(
                onTap: onBack,
                behavior: HitTestBehavior.opaque,
                child: const Padding(
                  padding: EdgeInsets.only(right: 8),
                  child: Icon(Icons.chevron_left_rounded, size: 28, color: _C.ink),
                ),
              ),
            Expanded(
              child: Text(title,
                  style: GoogleFonts.breeSerif(fontSize: 24, color: _C.ink)),
            ),
            GestureDetector(
              onTap: () => Navigator.pop(context),
              behavior: HitTestBehavior.opaque,
              child: const Padding(
                padding: EdgeInsets.all(4),
                child: Icon(Icons.close_rounded, size: 22, color: _C.ink600),
              ),
            ),
          ],
        ),
        const SizedBox(height: 6),
        Text(subtitle,
            style: GoogleFonts.figtree(fontSize: 14, height: 1.4, color: _C.ink600)),
        const SizedBox(height: 16),
      ],
    );
  }

  Widget _noticeBar() {
    if (_banner == null) return const SizedBox.shrink();
    return Container(
      width: double.infinity,
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
      decoration: BoxDecoration(
        color: _C.blushSoft,
        borderRadius: BorderRadius.circular(8),
      ),
      child: Text(_banner!,
          style: GoogleFonts.figtree(
              fontSize: 13,
              fontWeight: FontWeight.w600,
              color: _bannerError ? _C.error : _C.primary)),
    );
  }

  Widget _countRow({bool hint = true}) {
    final caption = GoogleFonts.figtree(fontSize: 12, color: _C.ink600);
    return Padding(
      padding: const EdgeInsets.only(bottom: 6),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text('${_links.length} ${_links.length == 1 ? 'link' : 'links'}',
              style: caption),
          if (hint && _links.length > 5) Text('Scroll for more', style: caption),
        ],
      ),
    );
  }

  Widget _divider() => Divider(height: 1, color: Colors.black.withOpacity(0.06));

  Widget _emptyState() {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 24),
      child: Center(
        child: Column(
          children: [
            SocialBadge(info: SocialLinks.info(SocialPlatform.other), size: 44),
            const SizedBox(height: 10),
            Text('No social links yet',
                style: GoogleFonts.figtree(
                    fontSize: 14, fontWeight: FontWeight.w600, color: _C.ink)),
            const SizedBox(height: 2),
            Text(
              widget.canManage
                  ? 'Add the places where your members can talk.'
                  : 'Check back when ${widget.bookclubName} adds them.',
              textAlign: TextAlign.center,
              style: GoogleFonts.figtree(fontSize: 12, color: _C.ink600),
            ),
          ],
        ),
      ),
    );
  }

  // ---- view + manage (one animated list) ----

  static Widget _leftLayout(Widget? current, List<Widget> previous) => Stack(
        alignment: Alignment.centerLeft,
        children: [...previous, if (current != null) current],
      );

  static Widget _topLeftLayout(Widget? current, List<Widget> previous) => Stack(
        alignment: Alignment.topLeft,
        children: [...previous, if (current != null) current],
      );

  static Widget _rightLayout(Widget? current, List<Widget> previous) => Stack(
        alignment: Alignment.centerRight,
        children: [...previous, if (current != null) current],
      );

  Widget _listHeader(bool managing) {
    final title = managing ? 'Manage links' : 'Connect with us';
    final subtitle = managing
        ? 'Add links or change the order members see them in.'
        : 'Find ${widget.bookclubName} on other platforms. Links open outside the app.';

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            AnimatedSize(
              duration: _anim,
              curve: _curve,
              alignment: Alignment.centerLeft,
              child: managing
                  ? GestureDetector(
                      onTap: () => _go(_Mode.view),
                      behavior: HitTestBehavior.opaque,
                      child: const Padding(
                        padding: EdgeInsets.only(right: 8),
                        child: Icon(Icons.chevron_left_rounded, size: 28, color: _C.ink),
                      ),
                    )
                  : const SizedBox.shrink(),
            ),
            Expanded(
              child: AnimatedSwitcher(
                duration: const Duration(milliseconds: 200),
                layoutBuilder: _leftLayout,
                child: Text(title,
                    key: ValueKey(title),
                    style: GoogleFonts.breeSerif(fontSize: 24, color: _C.ink)),
              ),
            ),
            GestureDetector(
              onTap: () => Navigator.pop(context),
              behavior: HitTestBehavior.opaque,
              child: const Padding(
                padding: EdgeInsets.all(4),
                child: Icon(Icons.close_rounded, size: 22, color: _C.ink600),
              ),
            ),
          ],
        ),
        const SizedBox(height: 6),
        AnimatedSwitcher(
          duration: const Duration(milliseconds: 200),
          layoutBuilder: _topLeftLayout,
          child: Text(subtitle,
              key: ValueKey(subtitle),
              style: GoogleFonts.figtree(fontSize: 14, height: 1.4, color: _C.ink600)),
        ),
        const SizedBox(height: 16),
      ],
    );
  }

  Widget _listBody() {
    final managing = _mode == _Mode.manage;

    return Column(
      key: const ValueKey('list'),
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _listHeader(managing),
        AnimatedSize(
          duration: const Duration(milliseconds: 200),
          curve: _curve,
          alignment: Alignment.topCenter,
          child: _noticeBar(),
        ),
        if (_links.isEmpty)
          _emptyState()
        else ...[
          _countRow(hint: !managing),
          Flexible(
            child: SingleChildScrollView(
              child: Column(
                children: [
                  for (int i = 0; i < _links.length; i++) _row(i, managing),
                ],
              ),
            ),
          ),
        ],
        if (widget.canManage) ...[
          const SizedBox(height: 16),
          AnimatedSwitcher(
            duration: const Duration(milliseconds: 220),
            child: managing
                ? _PrimaryBtn(
                    key: const ValueKey('add'),
                    label: 'Add a link',
                    enabled: !_busy,
                    onPressed: () => _go(_Mode.pick),
                  )
                : _OutlineBtn('Manage links', () => _go(_Mode.manage),
                    key: const ValueKey('manage')),
          ),
        ],
      ],
    );
  }

  /// One row that is a plain list item in view mode and turns into a
  /// manageable card (number, Edit, reorder) in manage mode.
  Widget _row(int i, bool managing) {
    final l = _links[i];
    final isLast = i == _links.length - 1;

    return Column(
      key: ValueKey(l.id),
      children: [
        GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: managing ? null : () => _open(l),
          child: AnimatedContainer(
            duration: _anim,
            curve: _curve,
            padding: EdgeInsets.symmetric(
                horizontal: managing ? 12 : 0, vertical: managing ? 8 : 10),
            decoration: BoxDecoration(
              color: managing ? _C.cream : _C.cream.withOpacity(0),
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: managing ? _C.blush : _C.blush.withOpacity(0)),
            ),
            child: Row(
              children: [
                AnimatedSize(
                  duration: _anim,
                  curve: _curve,
                  alignment: Alignment.centerLeft,
                  child: managing
                      ? SizedBox(
                          width: 24,
                          child: Text((i + 1).toString().padLeft(2, '0'),
                              style: GoogleFonts.figtree(fontSize: 11, color: _C.grey)),
                        )
                      : const SizedBox.shrink(),
                ),
                SocialBadge(info: l.info, size: 34),
                const SizedBox(width: 12),
                Expanded(child: _LinkTitles(l)),
                AnimatedSize(
                  duration: _anim,
                  curve: _curve,
                  alignment: Alignment.centerRight,
                  child: AnimatedSwitcher(
                    duration: const Duration(milliseconds: 200),
                    layoutBuilder: _rightLayout,
                    child: managing
                        ? Row(
                            key: const ValueKey('manage'),
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              GestureDetector(
                                onTap: () => _startEdit(l),
                                behavior: HitTestBehavior.opaque,
                                child: Padding(
                                  padding: const EdgeInsets.symmetric(
                                      horizontal: 10, vertical: 10),
                                  child: Text('Edit',
                                      style: GoogleFonts.figtree(
                                          fontSize: 13,
                                          fontWeight: FontWeight.w600,
                                          color: _C.primary)),
                                ),
                              ),
                              _reorder(i),
                            ],
                          )
                        : const Icon(Icons.open_in_new_rounded,
                            key: ValueKey('open'), size: 18, color: _C.primary),
                  ),
                ),
              ],
            ),
          ),
        ),
        if (!isLast)
          AnimatedContainer(
            duration: _anim,
            curve: _curve,
            height: managing ? 8 : 1,
            color: managing ? Colors.black.withOpacity(0) : Colors.black.withOpacity(0.06),
          ),
      ],
    );
  }

  /// One fixed up/down pair, always in the same place, faded when a move isn't possible.
  Widget _reorder(int i) {
    final canUp = i > 0;
    final canDown = i < _links.length - 1;

    Widget btn(IconData icon, bool on, VoidCallback onTap) => GestureDetector(
          onTap: on && !_busy ? onTap : null,
          behavior: HitTestBehavior.opaque,
          child: SizedBox(
            width: 28,
            height: 22,
            child: Icon(icon,
                size: 20, color: on ? _C.ink600 : _C.ink600.withOpacity(0.22)),
          ),
        );

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        btn(Icons.keyboard_arrow_up_rounded, canUp, () => _move(i, -1)),
        btn(Icons.keyboard_arrow_down_rounded, canDown, () => _move(i, 1)),
      ],
    );
  }

  // ---- pick a platform ----

  Widget _pickBody() {
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _header('Choose a platform', 'Select a service or add a custom link.',
            onBack: _single ? null : () => _go(_Mode.manage)),
        Flexible(
          child: ListView.separated(
            shrinkWrap: true,
            padding: EdgeInsets.zero,
            itemCount: _platforms.length,
            separatorBuilder: (_, __) => _divider(),
            itemBuilder: (_, i) {
              final p = _platforms[i];
              final info = SocialLinks.info(p);
              return InkWell(
                onTap: () => _startAdd(p),
                child: Padding(
                  padding: const EdgeInsets.symmetric(vertical: 11),
                  child: Row(
                    children: [
                      SocialBadge(info: info, size: 34),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Text(p == SocialPlatform.other ? 'Custom link' : info.label,
                            style: GoogleFonts.figtree(
                                fontSize: 15,
                                fontWeight: FontWeight.w600,
                                color: _C.ink)),
                      ),
                      const Icon(Icons.chevron_right_rounded, size: 20, color: _C.grey),
                    ],
                  ),
                ),
              );
            },
          ),
        ),
      ],
    );
  }

  // ---- add / edit form ----

  InputDecoration _decoration(String hint, {bool error = false}) {
    OutlineInputBorder border(Color c) => OutlineInputBorder(
          borderRadius: BorderRadius.circular(10),
          borderSide: BorderSide(color: c),
        );
    return InputDecoration(
      isDense: true,
      counterText: '',
      hintText: hint,
      hintStyle: GoogleFonts.figtree(fontSize: 14, color: _C.grey),
      contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
      enabledBorder: border(error ? _C.error : const Color(0xFFE2DADD)),
      border: border(error ? _C.error : const Color(0xFFE2DADD)),
      focusedBorder: border(error ? _C.error : _C.primary),
    );
  }

  Widget _fieldLabel(String t) => Text(t,
      style: GoogleFonts.figtree(
          fontSize: 12, fontWeight: FontWeight.w600, color: _C.ink));

  Widget _formBody() {
    final editing = _editing != null;
    final err = _urlTouched ? _validateUrl(_url.text) : null;
    final valid = _validateUrl(_url.text) == null;

    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _header(
          editing ? 'Edit social link' : 'Add social link',
          editing
              ? 'Update how this link appears to members.'
              : 'Share another place where members can find the club.',
          onBack: _leaveForm,
        ),
        _noticeBar(),
        Flexible(
          child: SingleChildScrollView(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _fieldLabel('Display name (optional)'),
                const SizedBox(height: 6),
                TextField(
                  controller: _label,
                  maxLength: 40,
                  cursorColor: _C.primary,
                  style: GoogleFonts.figtree(fontSize: 14),
                  decoration: _decoration('e.g. @deerbookclub'),
                ),
                const SizedBox(height: 14),
                _fieldLabel('URL'),
                const SizedBox(height: 6),
                TextField(
                  controller: _url,
                  keyboardType: TextInputType.url,
                  autocorrect: false,
                  enableSuggestions: false,
                  cursorColor: _C.primary,
                  style: GoogleFonts.figtree(fontSize: 14),
                  decoration: _decoration('https://', error: err != null),
                  onChanged: (_) => setState(() => _urlTouched = true),
                ),
                if (err != null)
                  Padding(
                    padding: const EdgeInsets.only(top: 6),
                    child: Text(err,
                        style: GoogleFonts.figtree(fontSize: 12, color: _C.error)),
                  ),
                const SizedBox(height: 18),
                Row(
                  children: [
                    Expanded(child: _OutlineBtn('Cancel', () => _go(_Mode.manage))),
                    const SizedBox(width: 12),
                    Expanded(
                      child: _PrimaryBtn(
                        label: editing ? 'Save changes' : 'Save link',
                        enabled: valid && !_busy,
                        onPressed: _save,
                      ),
                    ),
                  ],
                ),
                if (editing)
                  Center(
                    child: TextButton.icon(
                      onPressed: () => _go(_Mode.confirmDelete),
                      icon: const Icon(Icons.delete_outline_rounded,
                          size: 18, color: _C.primary),
                      label: Text('Delete link',
                          style: GoogleFonts.figtree(
                              fontSize: 13,
                              fontWeight: FontWeight.w600,
                              color: _C.primary)),
                    ),
                  ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  // ---- delete confirm ----

  Widget _deleteBody() {
    final l = _editing!;
    final name = l.subtitle != null ? '${l.title} (${l.subtitle})' : l.title;
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _header('Delete this link?',
            '$name will no longer appear in the club\'s social links.'),
        _noticeBar(),
        Row(
          children: [
            Expanded(child: _OutlineBtn('Cancel', () => _go(_Mode.form))),
            const SizedBox(width: 12),
            Expanded(
              child: _PrimaryBtn(
                label: 'Delete link',
                enabled: !_busy,
                onPressed: () => _run(() => SocialLinksService.remove(l.id),
                    _say(l.url, 'deleted'), _Mode.manage),
              ),
            ),
          ],
        ),
      ],
    );
  }
}

// ================================================================
// "JOIN OUR SOCIAL MEDIA" POPUP (new members, after the rules popup)
// ================================================================

Future<void> showSocialJoinPopup(
  BuildContext context, {
  required String bookclubName,
  required List<SocialLink> links,
}) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    isDismissible: false,
    enableDrag: false,
    backgroundColor: Colors.transparent,
    constraints: const BoxConstraints(maxWidth: 520),
    builder: (sheetContext) =>
        _JoinPopup(bookclubName: bookclubName, links: links),
  );
}

class _JoinPopup extends StatelessWidget {
  final String bookclubName;
  final List<SocialLink> links;
  const _JoinPopup({required this.bookclubName, required this.links});

  @override
  Widget build(BuildContext context) {
    final media = MediaQuery.of(context);
    return Container(
      constraints: BoxConstraints(maxHeight: media.size.height * 0.85),
      decoration: const BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
      child: SafeArea(
        left: false,
        right: false,
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(24, 28, 24, 16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 52,
                height: 52,
                decoration: const BoxDecoration(
                    color: _C.blushSoft, shape: BoxShape.circle),
                child: const Icon(Icons.forum_rounded, color: _C.primary, size: 26),
              ),
              const SizedBox(height: 14),
              Text('Join our social media',
                  textAlign: TextAlign.center,
                  style: GoogleFonts.breeSerif(fontSize: 24, color: _C.ink)),
              const SizedBox(height: 8),
              Text(
                'There\'s no chat inside the app, so these links are the only way to talk with the other members of $bookclubName. Join them now so you don\'t miss anything.',
                textAlign: TextAlign.center,
                style: GoogleFonts.figtree(fontSize: 14, height: 1.4, color: _C.ink600),
              ),
              const SizedBox(height: 16),
              Flexible(
                child: ListView.separated(
                  shrinkWrap: true,
                  padding: EdgeInsets.zero,
                  itemCount: links.length,
                  separatorBuilder: (_, __) =>
                      Divider(height: 1, color: Colors.black.withOpacity(0.06)),
                  itemBuilder: (_, i) => _LinkTile(
                    link: links[i],
                    onTap: () => SocialLinks.open(links[i].url),
                  ),
                ),
              ),
              const SizedBox(height: 16),
              _PrimaryBtn(label: 'Got it', onPressed: () => Navigator.pop(context)),
            ],
          ),
        ),
      ),
    );
  }
}