import 'package:supabase_flutter/supabase_flutter.dart';

/// One error, however many times it happened.
class AppErrorLine {
  final bool uncaught;
  final String message;
  final String? stack;
  final String version;
  final List<String> platforms;
  final int times;
  final int phones;
  final DateTime lastSeen;

  AppErrorLine.fromJson(Map j)
      : uncaught = j['uncaught'] as bool,
        message = j['message'] as String,
        stack = j['stack'] as String?,
        version = j['version'] as String,
        platforms = (j['platforms'] as List).cast<String>(),
        times = j['times'] as int,
        phones = j['phones'] as int,
        lastSeen = DateTime.parse(j['last_seen'] as String).toLocal();
}

/// The numbers on the owner's App stats page, worked out by the database.
class AppStats {
  final DateTime since;
  final int activeToday, activeWeek, activeWeekBefore, activeMonth;
  final num? daysAWeek; // of the last 7, for someone who came
  final List<({DateTime day, int people})> daily;
  final int accounts, newWeek, newWeekBefore, newMonth, deletedMonth, quiet;
  final List<({int days, int joined, int stayed})> retention;
  final int newPhones, phonesSignedIn, newAccounts, inClub, reading;
  final int clubs, clubsActiveWeek, readersWeek;
  final int minutesWeek, minutesWeekBefore, finishedMonth, droppedMonth;
  final Map<String, int> uses; // what -> people who did it in 30 days
  final int feedbackCount;
  final num? feedbackAverage;
  final List<int> feedbackStars; // answers with 5, 4, 3, 2 and 1 stars
  final List<({int stars, String message, String version, DateTime at})> notes;
  final int phonesWeek, phonesBrokeWeek;
  final List<({String version, int phones, int broke})> versions;
  final List<AppErrorLine> errors;

  AppStats.fromJson(Map j)
      : since = DateTime.parse(j['since'] as String),
        activeToday = j['active']['today'] as int,
        activeWeek = j['active']['week'] as int,
        activeWeekBefore = j['active']['week_before'] as int,
        daysAWeek = j['active']['days_a_week'] as num?,
        activeMonth = j['active']['month'] as int,
        daily = [
          for (final d in j['daily'] as List)
            (
              day: DateTime.parse(d['day'] as String),
              people: d['people'] as int
            ),
        ],
        accounts = j['accounts']['total'] as int,
        newWeek = j['accounts']['week'] as int,
        newWeekBefore = j['accounts']['week_before'] as int,
        newMonth = j['accounts']['month'] as int,
        deletedMonth = j['deleted_month'] as int,
        quiet = j['quiet'] as int,
        retention = [
          for (final r in j['retention'] as List)
            (
              days: r['days'] as int,
              joined: r['joined'] as int,
              stayed: r['stayed'] as int
            ),
        ],
        newPhones = j['steps']['phones'] as int,
        phonesSignedIn = j['steps']['signed_in'] as int,
        newAccounts = j['steps']['accounts'] as int,
        inClub = j['steps']['in_club'] as int,
        reading = j['steps']['reading'] as int,
        clubs = j['clubs']['total'] as int,
        clubsActiveWeek = j['clubs']['active_week'] as int,
        readersWeek = j['readers_week'] as int,
        minutesWeek = j['reading_minutes']['week'] as int,
        minutesWeekBefore = j['reading_minutes']['week_before'] as int,
        finishedMonth = j['books_month']['finished'] as int,
        droppedMonth = j['books_month']['dropped'] as int,
        uses = (j['uses'] as Map).cast<String, int>(),
        feedbackCount = j['feedback']['count'] as int,
        feedbackAverage = j['feedback']['average'] as num?,
        feedbackStars = (j['feedback']['stars'] as List).cast<int>(),
        notes = [
          for (final n in j['feedback']['notes'] as List)
            (
              stars: n['stars'] as int,
              message: n['message'] as String,
              version: n['version'] as String,
              at: DateTime.parse(n['at'] as String).toLocal(),
            ),
        ],
        versions = [
          for (final v in j['versions'] as List)
            (
              version: v['version'] as String,
              phones: v['phones'] as int,
              broke: v['broke'] as int
            ),
        ],
        phonesWeek = j['phones_week'] as int,
        phonesBrokeWeek = j['phones_broke_week'] as int,
        errors = [
          for (final e in j['errors'] as List) AppErrorLine.fromJson(e as Map),
        ];

  static SupabaseClient get _db => Supabase.instance.client;

  static Future<AppStats> load() async =>
      AppStats.fromJson(await _db.rpc('app_stats') as Map);

  /// Only decides if the row is shown. The database checks again for the page.
  static Future<bool> canSee() async {
    try {
      return await _db.rpc('is_app_admin') == true;
    } catch (_) {
      return false;
    }
  }
}
