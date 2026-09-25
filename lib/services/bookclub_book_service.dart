import 'package:supabase_flutter/supabase_flutter.dart';

class BookclubBookService {
  final SupabaseClient _supabase = Supabase.instance.client;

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