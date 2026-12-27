import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'package:deer_bookclub_app/models/year_end.dart';

/// Where someone is right now, so "watching" only counts the slideshow.
enum YearEndPlace { lobby, recap }

/// Who from the club is here right now, and the reactions they send. The
/// channel is private: the database only lets the club's members in. Without
/// a connection it simply shows nobody.
class YearEndLive {
  final YearEndRound round;
  final YearEndPlace place;

  /// Everyone here except me.
  final others = ValueNotifier<List<YearEndMember>>(const []);
  final _reactions = StreamController<String>.broadcast();

  /// Emoji sent by the others.
  Stream<String> get reactions => _reactions.stream;

  RealtimeChannel? _channel;
  DateTime _lastSent = DateTime(0);

  static SupabaseClient get _db => Supabase.instance.client;

  YearEndLive(this.round, this.place) {
    final me = _db.auth.currentUser?.id;
    if (me == null) return;
    final channel = _db.channel(
      'yearend:${round.clubId}',
      opts: RealtimeChannelConfig(key: me, private: true),
    );
    _channel = channel;
    channel
        .onPresenceSync((_) => _sync(channel, me))
        .onBroadcast(
          event: 'reaction',
          callback: (payload) {
            final emoji = payload['emoji'];
            if (!_reactions.isClosed && yearEndReactions.contains(emoji)) {
              _reactions.add(emoji as String);
            }
          },
        )
        .subscribe((status, error) {
          if (status == RealtimeSubscribeStatus.subscribed) {
            channel.track({'place': place.name});
          } else if (error != null) {
            debugPrint('YEAR-END LIVE ERROR: $error');
          }
        });
  }

  void _sync(RealtimeChannel channel, String me) {
    if (_channel == null) return;
    final here = {
      for (final s in channel.presenceState())
        if (s.presences.any((p) => p.payload['place'] == place.name)) s.key,
    };
    // names and pictures come from the club, never from the channel
    others.value = [
      for (final m in round.members)
        if (m.id != me && here.contains(m.id)) m,
    ];
  }

  /// At most about five a second, however fast someone taps.
  void react(String emoji) {
    final now = DateTime.now();
    if (now.difference(_lastSent) < const Duration(milliseconds: 200)) return;
    _lastSent = now;
    _channel?.sendBroadcastMessage(
      event: 'reaction',
      payload: {'emoji': emoji},
    );
  }

  void dispose() {
    final channel = _channel;
    _channel = null;
    if (channel != null) _db.removeChannel(channel);
    _reactions.close();
    others.dispose();
  }
}

const yearEndReactions = ['❤️', '😂', '😭', '🔥', '👏'];
