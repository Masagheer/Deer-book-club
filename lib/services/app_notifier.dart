import 'package:flutter/material.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class AppNotifier {
  static final _plugin = FlutterLocalNotificationsPlugin();
  static final _supabase = Supabase.instance.client;
  static RealtimeChannel? _channel;

  /// Call once in main(). `onTap` runs when the user taps a notification.
  static Future<void> init({required VoidCallback onTap}) async {
    const android = AndroidInitializationSettings('@mipmap/ic_launcher');

    await _plugin.initialize(
      settings: const InitializationSettings(
        android: android,
        iOS: DarwinInitializationSettings(), // iPhone and iPad need this
      ),
      onDidReceiveNotificationResponse: (_) => onTap(),
    );

    // Android 13+ asks the user for permission
    await _plugin
        .resolvePlatformSpecificImplementation<
            AndroidFlutterLocalNotificationsPlugin>()
        ?.requestNotificationsPermission();
  }

  /// Start listening. Call when a user is logged in.
  static Future<void> start() async {
    final user = _supabase.auth.currentUser;
    if (user == null) return;

    await stop(); // never listen twice

    _channel = _supabase
        .channel('notifications-${user.id}')
        .onPostgresChanges(
          event: PostgresChangeEvent.insert,
          schema: 'public',
          table: 'notifications',
          filter: PostgresChangeFilter(
            type: PostgresChangeFilterType.eq,
            column: 'recipient_id',
            value: user.id,
          ),
          callback: (payload) {
            final row = payload.newRecord;
            _show(
              (row['title'] as String?) ?? 'Deer Bookclub',
              (row['body'] as String?) ?? '',
            );
          },
        )
        .subscribe();

    debugPrint('NOTIFIER: listening');
  }

  /// Stop listening. Call on logout.
  static Future<void> stop() async {
    final channel = _channel;
    _channel = null;
    if (channel != null) {
      await _supabase.removeChannel(channel);
    }
  }

  static Future<void> _show(String title, String body) async {
    await _plugin.show(
      id: DateTime.now().millisecondsSinceEpoch ~/ 1000,
      title: title,
      body: body,
      notificationDetails: const NotificationDetails(
        android: AndroidNotificationDetails(
          'bookclub_updates',
          'Bookclub updates',
          channelDescription: 'Join requests and replies',
          importance: Importance.high,
          priority: Priority.high,
        ),
      ),
    );
  }
}