import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:deer_bookclub_app/widgets/headers/go_back_header_tab.dart';
import 'package:deer_bookclub_app/widgets/headers/footer.dart';
import 'package:deer_bookclub_app/widgets/Fields/custom_input_field.dart';
import 'package:deer_bookclub_app/widgets/buttons/collapsible.dart';
import 'package:deer_bookclub_app/services/bookclub_book_service.dart';
import 'package:deer_bookclub_app/services/local_storage_service.dart';
import 'package:deer_bookclub_app/services/network_guard.dart';
import 'package:deer_bookclub_app/services/image_crop_service.dart';
import 'package:deer_bookclub_app/models/book.dart';
import 'package:deer_bookclub_app/services/image_cache.dart';

class CurrentBookSettingsPage extends StatefulWidget {
  final String bookclubId;
  final String bookclubBookId;
  final Book currentBook;

  const CurrentBookSettingsPage({
    super.key,
    required this.bookclubId,
    required this.bookclubBookId,
    required this.currentBook,
  });

  @override
  State<CurrentBookSettingsPage> createState() =>
      _CurrentBookSettingsPageState();
}

class _CurrentBookSettingsPageState extends State<CurrentBookSettingsPage> {
  final BookclubBookService _bookclubBookService = BookclubBookService();
  final LocalStorageService _localStorage = LocalStorageService();

  static const String _coverBucket = 'bookclub-book-covers';

  bool changesDetected = false;
  final bookTitleController = TextEditingController();
  String? originalBookTitle;

  // new cover picked from the gallery (not uploaded until the check is pressed)
  File? _selectedCover;

  String? titleError;

  bool _deletingBook = false;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    loadBookTitle();

    bookTitleController.addListener(_checkForChanges);
  }

  void loadBookTitle() {
    // initially add the name of the book
    final loadedTitle = widget.currentBook.title;
    bookTitleController.text = loadedTitle;
    originalBookTitle = loadedTitle;
  }

    void _checkForChanges() {
      final currentBookTitle = bookTitleController.text.trim();
      final error = _validateTitle(currentBookTitle);

      final newChangesDetected = error == null &&
          (currentBookTitle != originalBookTitle || _selectedCover != null);

      if (changesDetected != newChangesDetected || titleError != error) {
        setState(() {
          changesDetected = newChangesDetected;
          titleError = error;
        });
      }
    }

  // void _checkForChanges() {
  //   final currentBookTitle = bookTitleController.text.trim();

  //   final newChangesDetected =
  //       currentBookTitle != originalBookTitle || _selectedCover != null;

  //   if (changesDetected != newChangesDetected) {
  //     setState(() {
  //       changesDetected = newChangesDetected;
  //     });
  //   }

  //   print(
  //     'BOOK CHANGES: '
  //     'name=${currentBookTitle != originalBookTitle}, '
  //     'cover=${_selectedCover != null}',
  //   );
  // }

  String? _validateTitle(String value) {
    final t = value.trim();
    if (t.isEmpty) return 'Book name must not be empty';
    if (t.length > 100) return 'Book name must be 100 characters or less';
    return null;
  }

  // ================================================================
  // COVER
  // ================================================================

  Future<void> _pickCover() async {
    if (_saving || _deletingBook) return;
    final cropped = await ImageCropService.pickAndCrop(context, CropShape.bookCover);

    // final cropped = await ImageCropService.pickAndCrop(CropShape.bookCover);
    if (cropped == null || !mounted) return;

    setState(() => _selectedCover = cropped);
    _checkForChanges();
  }

  /// Asks the server to delete every cover in this book's folder except the
  /// new one (the old cover + any leftovers). Runs with the service role,
  /// so it doesn't depend on Storage policies.
  Future<void> _cleanupOldCovers(String keepUrl) async {
    try {
      final response = await Supabase.instance.client.functions.invoke(
        'cleanup-old-images',
        body: {
          'type': 'book_cover',
          'bookclubId': widget.bookclubId,
          'bookId': widget.bookclubBookId,
          'keepUrl': keepUrl,
        },
      );
      debugPrint('COVER CLEANUP: ${response.data}');
    } catch (e) {
      debugPrint('COVER CLEANUP ERROR: $e');
    }
  }

  /// Puts the new cover in the local copy the details page uses
  /// and clears Flutter's image cache for the old one.
  Future<void> _refreshLocalCover(File newCover, String? oldUrl) async {
    try {
      final directory =
          await _localStorage.getBookclubDirectory(widget.bookclubId);
      final localCover = File('${directory.path}/current_book/cover.jpg');

      await localCover.parent.create(recursive: true);
      await localCover.writeAsBytes(await newCover.readAsBytes());
      await FileImage(localCover).evict();
    } catch (e) {
      debugPrint('LOCAL COVER REFRESH ERROR: $e');
    }

    if (oldUrl != null && oldUrl.isNotEmpty) {
      await evictNetImage(oldUrl);
    }
  }

  /// If the upload worked but saving the row failed, don't leave a stray file
  Future<void> _removeUploadedCover(String? path) async {
    if (path == null) return;

    try {
      await Supabase.instance.client.storage
          .from(_coverBucket)
          .remove([path]);
    } catch (e) {
      debugPrint('UPLOADED COVER CLEANUP ERROR: $e');
    }
  }

  // ================================================================
  // SAVE
  // ================================================================

  Future<void> _saveChanges() async {
    if (_saving || _deletingBook) return;

    final online = await NetworkGuard.ensureOnline(
      context,
      message: 'You\'re not connected to the internet.',
    );
    if (!online || !mounted) {
      return;
    }

    setState(() => _saving = true);

    String? uploadedPath;

    try {
      final newTitle = bookTitleController.text.trim();
      final oldCoverUrl = widget.currentBook.coverUrl;

      final updates = <String, dynamic>{
        'title': newTitle,
      };

      String? newCoverUrl;

      if (_selectedCover != null) {
        uploadedPath =
            '${widget.bookclubId}/${widget.bookclubBookId}/${DateTime.now().millisecondsSinceEpoch}.jpg';

        await Supabase.instance.client.storage
            .from(_coverBucket)
            .upload(
              uploadedPath,
              _selectedCover!,
              fileOptions: const FileOptions(
                contentType: 'image/jpeg',
                cacheControl: '604800', // a week: a new picture gets a new URL
              ),
            );

        newCoverUrl = Supabase.instance.client.storage
            .from(_coverBucket)
            .getPublicUrl(uploadedPath);

        updates['cover_url'] = newCoverUrl;
      }

      debugPrint('-----------------------------');
      debugPrint('SAVING BOOK: $updates');
      debugPrint('BOOK ID: ${widget.bookclubBookId}');
      debugPrint('-----------------------------');

      final updatedBook = await Supabase.instance.client
          .from('bookclub_books')
          .update(updates)
          .eq('id', widget.currentBook.id!)
          .select('id, bookclub_id, title, cover_url')
          .single();

      debugPrint('UPDATED BOOK FROM SUPABASE: $updatedBook');

      // The old cover isn't needed anymore: cache + Storage
      if (newCoverUrl != null && _selectedCover != null) {
        await _refreshLocalCover(_selectedCover!, oldCoverUrl);
        await _cleanupOldCovers(newCoverUrl);
      }

      if (!mounted) return;

      setState(() {
        originalBookTitle = newTitle;
        _selectedCover = null;
        changesDetected = false;
        _saving = false;
      });

      Navigator.pop(context, 'updated');
    } on StorageException catch (error) {
      debugPrint('SUPABASE STORAGE ERROR SAVING COVER: ${error.message}');

      if (!mounted) return;
      setState(() => _saving = false);

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Failed to upload cover: ${error.message}'),
        ),
      );
    } on PostgrestException catch (error) {
      debugPrint('SUPABASE ERROR SAVING BOOK:');
      debugPrint('message: ${error.message}');
      debugPrint('code: ${error.code}');
      debugPrint('details: ${error.details}');
      debugPrint('hint: ${error.hint}');

      await _removeUploadedCover(uploadedPath);

      if (!mounted) return;
      setState(() => _saving = false);

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Failed to save: ${error.message}'),
        ),
      );
    } catch (error) {
      debugPrint('ERROR SAVING BOOK: $error');

      await _removeUploadedCover(uploadedPath);

      if (!mounted) return;
      setState(() => _saving = false);

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Failed to save book'),
        ),
      );
    }
  }

  // ================================================================
  // DELETE BOOK
  // ================================================================

  Future<void> _deleteBook() async {
    final online = await NetworkGuard.ensureOnline(
      context,
      message: 'You\'re not connected to the internet.',
    );
    if (!online) {
      return;
    }

    if (_deletingBook || _saving) return;

    setState(() {
      _deletingBook = true;
    });

    try {
      await _bookclubBookService.deleteBookclubBook(
        bookId: widget.bookclubBookId,
      );

      if (!mounted) return;

      Navigator.pop(context, 'deleted');
    } catch (e) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            e.toString().replaceFirst('Exception: ', ''),
          ),
        ),
      );

      setState(() {
        _deletingBook = false;
      });
    }
  }

  @override
  void dispose() {
    bookTitleController.removeListener(_checkForChanges);
    bookTitleController.dispose();
    super.dispose();
  }

  // ================================================================
  // UI
  // ================================================================

  Widget _buildCoverImage() {
    if (_selectedCover != null) {
      return Image.file(_selectedCover!, fit: BoxFit.cover);
    }

    if (widget.currentBook.coverUrl != null) {
      return Image(
        image: netImage(widget.currentBook.coverUrl!, width: kCoverWidth),
        fit: BoxFit.cover,
        errorBuilder: (context, error, stackTrace) =>
            Image.asset('assets/bookplaceholder.png', fit: BoxFit.cover),
      );
    }

    return Image.asset('assets/bookplaceholder.png', fit: BoxFit.cover);
  }

  Widget _buildEditableCover() {
    return GestureDetector(
      onTap: _pickCover,
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          Container(
            width: 150,
            height: 225,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(12),
            ),
            clipBehavior: Clip.antiAlias,
            child: _buildCoverImage(),
          ),

          // pen
          Positioned(
            right: 10,
            top: 10,
            child: Container(
              width: 36,
              height: 36,
              decoration: BoxDecoration(
                color: Colors.white,
                shape: BoxShape.circle,
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withOpacity(0.12),
                    blurRadius: 8,
                    offset: const Offset(0, 2),
                  ),
                ],
              ),
              child: Center(
                child: SvgPicture.asset(
                  'assets/svgs/edit_pen.svg',
                  width: 16,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      body: Stack(
        children: [
          SafeArea(
            child: SingleChildScrollView(
              padding: EdgeInsets.only(
                // clears the header, with or without a status bar
                top: (125 - MediaQuery.paddingOf(context).top).clamp(0.0, 125.0),
                left: 5,
                right: 5,
                bottom: 140,
              ),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  _buildEditableCover(),

                  const SizedBox(height: 30),

                  Padding(padding: EdgeInsetsGeometry.only(left: 10, right: 10),
                  child: Column(
                      children: [
                        const SizedBox(height: 30),
                        CustomInputField(
                          label: "Book Name",
                          textController: bookTitleController,
                          enableError: titleError != null,
                          errorMessage: titleError,
                        ),
                        const SizedBox(height: 30),
                      ],
                    ),
                  ),
                  

                  // CollapsibleField(
                  //   title: "Basic Info",
                  //   type: "Arrow",
                  //   child: Column(
                  //     children: [
                  //       const SizedBox(height: 30),
                  //       CustomInputField(
                  //         label: "Book Name",
                  //         textController: bookTitleController,
                  //       ),
                  //       const SizedBox(height: 30),
                  //     ],
                  //   ),
                  // ),

                  Material(
                    color: Colors.transparent,
                    child: InkWell(
                      onTap: _deleteBook,
                      child: Padding(
                        padding: const EdgeInsets.symmetric(
                          vertical: 18,
                          horizontal: 16,
                        ),
                        child: Footer(
                          description: "We’ve decided not to continue this book",
                          link: "DNF/Delete Book",
                          onTap: () {
                            if (!_deletingBook) {
                              _deleteBook();
                            }
                          },
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),

          // HEADER
          GoBackHeaderTab(
            pageName: "Current Book Settings",
            goBackLabel: "Cancel",
            onPressed: () {
              Navigator.pop(context);
            },
            icon: 'assets/svgs/check.svg',
            onIconPressed: (changesDetected && !_saving) ? _saveChanges : null,
            iconOpacity: (changesDetected && !_saving) ? 1.0 : 0.0,
            isLoading: _saving,
          ),

          // loading overlay (saving or deleting)
          if (_deletingBook)
            Positioned.fill(
              child: Container(
                color: Colors.white.withOpacity(0.7),
                child: const Center(child: CircularProgressIndicator()),
              ),
            ),
        ],
      ),
    );
  }
}