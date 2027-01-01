import 'dart:io';

import 'package:flutter/widgets.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'package:deer_bookclub_app/models/book.dart';
import 'package:deer_bookclub_app/services/image_cache.dart';
import 'package:deer_bookclub_app/services/local_storage_service.dart';

/// What the owner and admins can change about the bookclub's current book.
class BookclubBookService {
  final SupabaseClient _supabase = Supabase.instance.client;

  static const _coverBucket = 'bookclub-book-covers';

  /// Changes how members get the book: from [link], each their own copy, or
  /// the club's file when [link] is null, which has to be allowed: they
  /// confirmed it, or [withPass] they may share anything.
  Future<void> setSource(String bookId, String? link,
      {bool withPass = false}) async {
    if (link != null) {
      // first, so members always have somewhere to go
      await _supabase
          .from('bookclub_books')
          .update({'copy_url': link})
          .eq('id', bookId)
          .select('id')
          .single();
    }
    if (link == null && withPass) {
      await _supabase.rpc('share_with_pass', params: {'p_book': bookId});
      return;
    }
    await _supabase.rpc('set_book_shared',
        params: {'p_book': bookId, 'p_on': link == null});
  }

  /// Attaches the website where members can listen to the book, or removes it
  /// when [url] is null.
  Future<void> setAudiobook(String bookId, String? url) => _supabase
      .from('bookclub_books')
      .update({'audiobook_url': url})
      .eq('id', bookId)
      .select('id')
      .single(); // fails when the database didn't let us

  /// Saves the title and, when there is one, the new cover.
  Future<void> updateBook({
    required Book book,
    required String title,
    File? cover,
  }) async {
    final covers = _supabase.storage.from(_coverBucket);
    // a new picture gets a new address, so nobody keeps seeing the old one
    final path = cover == null
        ? null
        : '${book.bookclubId}/${book.id}/${DateTime.now().millisecondsSinceEpoch}.jpg';
    String? url;

    try {
      if (cover != null) {
        await covers.upload(
          path!,
          cover,
          fileOptions: const FileOptions(
            contentType: 'image/jpeg',
            cacheControl: '604800', // a week
          ),
        );
        url = covers.getPublicUrl(path);
      }
      // .single() fails when the database didn't let us change the row
      await _supabase
          .from('bookclub_books')
          .update({
            'title': title,
            if (url != null) 'cover_url': url,
          })
          .eq('id', book.id!)
          .select('id')
          .single();
    } catch (_) {
      // don't leave a picture behind that no book uses
      if (path != null) {
        try {
          await covers.remove([path]);
        } catch (e) {
          debugPrint('UPLOADED COVER CLEANUP ERROR: $e');
        }
      }
      rethrow;
    }

    if (cover != null) {
      await _refreshLocalCover(book, cover);
      await _cleanupOldCovers(book, url!);
    }
  }

  /// Puts the new cover in the copy kept on the phone and forgets the old one.
  Future<void> _refreshLocalCover(Book book, File cover) async {
    try {
      final club =
          await LocalStorageService().getBookclubDirectory(book.bookclubId!);
      final local = File('${club.path}/current_book/cover.jpg');
      await local.parent.create(recursive: true);
      await local.writeAsBytes(await cover.readAsBytes());
      await FileImage(local).evict();
    } catch (e) {
      debugPrint('LOCAL COVER REFRESH ERROR: $e');
    }
    final old = book.coverUrl;
    if (old != null && old.isNotEmpty) await evictNetImage(old);
  }

  /// Asks the server to delete every cover of this book except the new one.
  Future<void> _cleanupOldCovers(Book book, String keepUrl) async {
    try {
      await _supabase.functions.invoke('cleanup-old-images', body: {
        'type': 'book_cover',
        'bookclubId': book.bookclubId,
        'bookId': book.id,
        'keepUrl': keepUrl,
      });
    } catch (e) {
      debugPrint('COVER CLEANUP ERROR: $e');
    }
  }

  Future<void> deleteBookclubBook({
    required String bookId,
  }) async {
    final response = await _supabase.functions.invoke(
      'delete-bookclub-book',
      body: {
        'bookId': bookId,
      },
    );

    if (response.status != 200) {
      final error = response.data;

      throw Exception(
        error is Map && error['error'] != null
            ? error['error']
            : 'Failed to delete book',
      );
    }
  }
}
