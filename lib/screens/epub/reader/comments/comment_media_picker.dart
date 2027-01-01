import 'dart:async';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:image_picker/image_picker.dart';

import '../models/reader_settings.dart';
import 'comment_models.dart';
import 'comment_service.dart';
import 'giphy_service.dart';
import 'package:deer_bookclub_app/services/image_cache.dart';
import 'package:deer_bookclub_app/widgets/Fields/app_search_bar.dart';

/// A picture waiting to be sent with a comment.
class PendingMedia {
  final File? file; // from the camera or gallery, uploaded when you send
  final String? url; // already hosted (GIPHY, a link, a sticker)
  final String type; // image | gif | sticker
  final String ext;

  const PendingMedia({
    this.file,
    this.url,
    required this.type,
    this.ext = 'jpg',
  });
}

const List<String> _okExt = ['jpg', 'jpeg', 'png', 'gif', 'webp'];

Future<File?> _pickFile({
  required bool shrink,
  ImageSource source = ImageSource.gallery,
}) async {
  final x = await ImagePicker().pickImage(
    source: source,
    // GIFs are left untouched by the plugin, so they keep moving
    maxWidth: shrink ? 1600 : null,
    imageQuality: shrink ? 85 : null,
  );
  return x == null ? null : File(x.path);
}

String _extOf(String path) {
  final e = path.split('.').last.toLowerCase();
  return _okExt.contains(e) ? e : 'jpg';
}

/// What to tell the reader when a picture could not be added.
String attachErrorMessage(Object error) {
  if (error is PlatformException) {
    switch (error.code) {
      case 'camera_access_denied':
      case 'camera_access_restricted':
        return 'The camera is turned off for Deer Bookclub. '
            'You can allow it in your phone settings.';
      case 'no_available_camera':
        return 'No camera was found on this device.';
    }
  }
  return 'Could not add that picture.';
}

/// Opens the attach menu and returns what the user chose (or null).
Future<PendingMedia?> pickAttachment({
  required BuildContext context,
  required ReaderPalette palette,
  required String bookclubId,
}) async {
  final p = palette;

  final choice = await showModalBottomSheet<String>(
    context: context,
    backgroundColor: p.bar,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(18)),
    ),
    builder: (ctx) {
      Widget tile(IconData icon, String label, String value) => ListTile(
            leading: Icon(icon, color: p.text),
            title: Text(label,
                style: GoogleFonts.figtree(fontSize: 15, color: p.text)),
            onTap: () => Navigator.pop(ctx, value),
          );
      return SafeArea(
        left: false,
        right: false,
        // scrolls when the phone is sideways and the menu is taller than it
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const SizedBox(height: 8),
              tile(Icons.photo_camera_outlined, 'Take a photo', 'camera'),
              tile(
                  Icons.photo_outlined, 'Photo or GIF from gallery', 'gallery'),
              tile(Icons.gif_box_outlined, 'Search GIFs', 'giphy'),
              tile(Icons.link, 'GIF or image link', 'link'),
              tile(Icons.emoji_emotions_outlined, 'Stickers', 'sticker'),
              const SizedBox(height: 8),
            ],
          ),
        ),
      );
    },
  );

  if (choice == null || !context.mounted) return null;

  switch (choice) {
    case 'camera':
      final f = await _pickFile(shrink: true, source: ImageSource.camera);
      if (f == null) return null;
      return PendingMedia(file: f, type: 'image', ext: _extOf(f.path));

    case 'gallery':
      final f = await _pickFile(shrink: true);
      if (f == null) return null;
      final ext = _extOf(f.path);
      return PendingMedia(
        file: f,
        type: ext == 'gif' ? 'gif' : 'image',
        ext: ext,
      );

    case 'giphy':
      return showModalBottomSheet<PendingMedia>(
        context: context,
        isScrollControlled: true,
        backgroundColor: Colors.transparent,
        builder: (_) => _GiphySheet(palette: p),
      );

    case 'link':
      return _askLink(context, p);

    case 'sticker':
      return showModalBottomSheet<PendingMedia>(
        context: context,
        isScrollControlled: true,
        backgroundColor: Colors.transparent,
        builder: (_) => _StickerSheet(palette: p, bookclubId: bookclubId),
      );
  }
  return null;
}

// ================================================================
// GIF / IMAGE LINK
// ================================================================

Future<PendingMedia?> _askLink(BuildContext context, ReaderPalette p) {
  final controller = TextEditingController();
  String? error;

  return showDialog<PendingMedia>(
    context: context,
    builder: (ctx) => StatefulBuilder(
      builder: (ctx, setState) => AlertDialog(
        backgroundColor: p.bar,
        title: Text('Paste a link',
            style: GoogleFonts.figtree(color: p.text)),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            TextField(
              controller: controller,
              autofocus: true,
              keyboardType: TextInputType.url,
              cursorColor: p.accent(context),
              style: GoogleFonts.figtree(color: p.text),
              decoration: InputDecoration(
                hintText: 'https://…/funny.gif',
                hintStyle: GoogleFonts.figtree(color: p.muted),
                errorText: error,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              'Use the direct link to the picture (it usually ends in .gif, .png or .jpg).',
              style: GoogleFonts.figtree(fontSize: 12, color: p.muted),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: Text('Cancel', style: GoogleFonts.figtree(color: p.text)),
          ),
          TextButton(
            onPressed: () {
              final text = controller.text.trim();
              final uri = Uri.tryParse(text);
              final valid = uri != null &&
                  uri.scheme == 'https' &&
                  uri.host.isNotEmpty;
              final path = (uri?.path ?? '').toLowerCase();
              final looksLikeImage = _okExt.any((e) => path.endsWith('.$e')) ||
                  (uri?.host.contains('giphy.com') ?? false) ||
                  (uri?.host.contains('tenor.com') ?? false) ||
                  (uri?.host.contains('imgur.com') ?? false);
              if (!valid || !looksLikeImage) {
                setState(() => error = 'Paste a direct https link to a picture');
                return;
              }
              Navigator.pop(
                ctx,
                PendingMedia(
                  url: text,
                  type: path.endsWith('.gif') ||
                          (uri!.host.contains('giphy.com') ||
                              uri.host.contains('tenor.com'))
                      ? 'gif'
                      : 'image',
                ),
              );
            },
            child: Text('Add',
                style: GoogleFonts.figtree(
                    color: p.accent(context), fontWeight: FontWeight.w700)),
          ),
        ],
      ),
    ),
  ).whenComplete(() => Future.delayed(
        const Duration(milliseconds: 300),
        controller.dispose,
      ));
}

// ================================================================
// GIPHY SEARCH
// ================================================================

class _GiphySheet extends StatefulWidget {
  final ReaderPalette palette;
  const _GiphySheet({required this.palette});

  @override
  State<_GiphySheet> createState() => _GiphySheetState();
}

class _GiphySheetState extends State<_GiphySheet> {
  final TextEditingController _search = TextEditingController();
  Timer? _debounce;
  List<GifItem> _items = [];
  bool _loading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _run('');
  }

  @override
  void dispose() {
    _debounce?.cancel();
    _search.dispose();
    super.dispose();
  }

  Future<void> _run(String q) async {
    if (!GiphyService.hasKey) {
      setState(() {
        _loading = false;
        _error = 'Add your GIPHY API key in giphy_service.dart';
      });
      return;
    }
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final list = await GiphyService.load(q);
      // The text changed while this was loading, so these are old results.
      if (!mounted || q != _search.text) return;
      setState(() {
        _items = list;
        _loading = false;
      });
    } catch (e) {
      if (!mounted || q != _search.text) return;
      setState(() {
        _loading = false;
        _error = 'Could not load GIFs. Check your connection.';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final p = widget.palette;
    final media = MediaQuery.of(context);

    return Padding(
      padding: EdgeInsets.only(bottom: media.viewInsets.bottom),
      child: Container(
        height: media.size.height * 0.7,
        decoration: BoxDecoration(
          color: p.bar,
          borderRadius: const BorderRadius.vertical(top: Radius.circular(22)),
        ),
        child: Column(
          children: [
            const SizedBox(height: 12),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: AppSearchBar(
                controller: _search,
                placeholder: 'Search GIFs',
                textColor: p.text,
                hintColor: p.muted,
                onChanged: (v) {
                  _debounce?.cancel();
                  _debounce = Timer(
                    const Duration(milliseconds: 400),
                    () => _run(v),
                  );
                },
                onSubmitted: (v) {
                  _debounce?.cancel();
                  _run(v);
                },
              ),
            ),
            Expanded(child: _body(p)),
            Padding(
              padding: EdgeInsets.fromLTRB(
                  16, 6, 16, 8 + media.padding.bottom),
              child: Text(
                'Powered by GIPHY',
                style: GoogleFonts.figtree(fontSize: 11, color: p.muted),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _body(ReaderPalette p) {
    if (_loading) {
      return Center(
        child: CircularProgressIndicator(color: p.accent(context)),
      );
    }
    if (_error != null) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Text(_error!,
              textAlign: TextAlign.center,
              style: GoogleFonts.figtree(color: p.muted)),
        ),
      );
    }
    if (_items.isEmpty) {
      return Center(
        child: Text('No GIFs found',
            style: GoogleFonts.figtree(color: p.muted)),
      );
    }

    return GridView.builder(
      padding: const EdgeInsets.fromLTRB(12, 12, 12, 4),
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 2,
        mainAxisSpacing: 8,
        crossAxisSpacing: 8,
      ),
      itemCount: _items.length,
      itemBuilder: (context, i) {
        final g = _items[i];
        return GestureDetector(
          onTap: () => Navigator.pop(
            context,
            PendingMedia(url: g.url, type: 'gif'),
          ),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(10),
            child: Image.network(
              g.url,
              fit: BoxFit.cover,
              errorBuilder: (_, __, ___) => Container(color: p.track),
            ),
          ),
        );
      },
    );
  }
}

// ================================================================
// STICKERS
// ================================================================

class _StickerSheet extends StatefulWidget {
  final ReaderPalette palette;
  final String bookclubId;
  const _StickerSheet({required this.palette, required this.bookclubId});

  @override
  State<_StickerSheet> createState() => _StickerSheetState();
}

class _StickerSheetState extends State<_StickerSheet> {
  List<Sticker> _stickers = [];
  bool _admin = false;
  bool _loading = true;
  bool _busy = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      final results = await Future.wait([
        CommentService.loadStickers(widget.bookclubId),
        CommentService.isAdmin(widget.bookclubId),
      ]);
      if (!mounted) return;
      setState(() {
        _stickers = results[0] as List<Sticker>;
        _admin = results[1] as bool;
        _loading = false;
        _error = null;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _error = 'Could not load stickers.';
      });
    }
  }

  Future<void> _add() async {
    if (_busy) return;
    try {
      final f = await _pickFile(shrink: false);
      if (f == null) return;
      setState(() => _busy = true);
      await CommentService.addSticker(
        bookclubId: widget.bookclubId,
        file: f,
        ext: _extOf(f.path),
      );
      await _load();
    } catch (e) {
      if (mounted) {
        setState(() => _error = e.toString().replaceFirst('Exception: ', ''));
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _remove(Sticker s) async {
    final p = widget.palette;
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: p.bar,
        title: Text('Delete this sticker?',
            style: GoogleFonts.figtree(color: p.text)),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: Text('Cancel', style: GoogleFonts.figtree(color: p.text)),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: Text('Delete',
                style: GoogleFonts.figtree(color: p.accent(context))),
          ),
        ],
      ),
    );
    if (ok != true) return;
    try {
      await CommentService.deleteSticker(s);
      await _load();
    } catch (e) {
      if (mounted) setState(() => _error = 'Could not delete the sticker.');
    }
  }

  @override
  Widget build(BuildContext context) {
    final p = widget.palette;
    final media = MediaQuery.of(context);

    return Container(
      height: media.size.height * 0.5,
      decoration: BoxDecoration(
        color: p.bar,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(22)),
      ),
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 16, 20, 4),
            child: Row(
              children: [
                Expanded(
                  child: Text('Stickers',
                      style:
                          GoogleFonts.breeSerif(fontSize: 20, color: p.text)),
                ),
                if (_admin)
                  Text('PNG works best (transparent) • hold to delete',
                      style:
                          GoogleFonts.figtree(fontSize: 11, color: p.muted)),
              ],
            ),
          ),
          if (_error != null)
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              child: Align(
                alignment: Alignment.centerLeft,
                child: Text(_error!,
                    style: GoogleFonts.figtree(
                        fontSize: 12, color: p.accent(context))),
              ),
            ),
          Expanded(child: _grid(p, media.padding.bottom)),
        ],
      ),
    );
  }

  Widget _grid(ReaderPalette p, double bottomSafe) {
    if (_loading) {
      return Center(
        child: CircularProgressIndicator(color: p.accent(context)),
      );
    }

    final count = _stickers.length + (_admin ? 1 : 0);
    if (count == 0) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(32),
          child: Text(
            'No stickers yet.\nThe bookclub owner or admins can add some.',
            textAlign: TextAlign.center,
            style: GoogleFonts.figtree(fontSize: 14, color: p.muted),
          ),
        ),
      );
    }

    return GridView.builder(
      padding: EdgeInsets.fromLTRB(16, 12, 16, 12 + bottomSafe),
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 4,
        mainAxisSpacing: 10,
        crossAxisSpacing: 10,
      ),
      itemCount: count,
      itemBuilder: (context, i) {
        // the + tile comes first for admins
        if (_admin && i == 0) {
          return InkWell(
            borderRadius: BorderRadius.circular(12),
            onTap: _add,
            child: Container(
              decoration: BoxDecoration(
                border: Border.all(color: p.track, width: 1.5),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Center(
                child: _busy
                    ? SizedBox(
                        width: 22,
                        height: 22,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: p.accent(context),
                        ),
                      )
                    : Icon(Icons.add, color: p.text),
              ),
            ),
          );
        }

        final s = _stickers[i - (_admin ? 1 : 0)];
        return GestureDetector(
          onTap: () => Navigator.pop(
          context,
            PendingMedia(url: s.url, type: 'sticker'),
          ),
          onLongPress: _admin ? () => _remove(s) : null,
          child: Image(
            image: netImage(s.url),
            fit: BoxFit.contain,
            errorBuilder: (_, __, ___) =>
                Icon(Icons.broken_image_outlined, color: p.muted),
          ),
        );
      },
    );
  }
}