import 'package:supabase_flutter/supabase_flutter.dart';

enum SupportRequestType { contact, bug }

class SupportService {
  /// Sends a support request. Throws if it fails.
  static Future<void> send({
    required SupportRequestType type,
    required String subject,
    required String message,
  }) async {
    final response = await Supabase.instance.client.functions.invoke(
      'send-support-email',
      body: {
        'type': type == SupportRequestType.bug ? 'bug' : 'contact',
        'subject': subject.trim(),
        'message': message.trim(),
      },
    );

    if (response.status != 200) {
      throw Exception(response.data?['error'] ?? 'Failed to send');
    }
  }
}