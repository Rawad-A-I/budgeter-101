import 'package:intl/intl.dart';
import 'package:timezone/data/latest.dart' as tz_data;
import 'package:timezone/timezone.dart' as tz;

/// Calendar and timezone helpers. Transaction instants are stored UTC in SQLite;
/// user-facing dates/times use [beirutLocation] (Asia/Beirut).
class AppDateUtils {
  static const beirutLocationName = 'Asia/Beirut';

  static bool _initialized = false;

  static void ensureInitialized() {
    if (_initialized) return;
    tz_data.initializeTimeZones();
    _initialized = true;
  }

  static tz.Location get beirutLocation {
    ensureInitialized();
    return tz.getLocation(beirutLocationName);
  }

  static tz.TZDateTime beirutNow() {
    ensureInitialized();
    return tz.TZDateTime.now(beirutLocation);
  }

  /// UTC instant → Beirut wall clock.
  static tz.TZDateTime toBeirut(DateTime stored) {
    ensureInitialized();
    return tz.TZDateTime.from(stored.toUtc(), beirutLocation);
  }

  /// Beirut wall-clock components → UTC instant for persistence.
  static DateTime utcFromBeirut(
    int year,
    int month,
    int day, [
    int hour = 0,
    int minute = 0,
    int second = 0,
  ]) {
    ensureInitialized();
    return tz.TZDateTime(
      beirutLocation,
      year,
      month,
      day,
      hour,
      minute,
      second,
    ).toUtc();
  }

  static DateTime utcFromBeirutDateTime(tz.TZDateTime local) => local.toUtc();

  /// Treat a legacy naive [DateTime] as Beirut-local and return UTC.
  static DateTime migrateNaiveToUtc(DateTime naive) => utcFromBeirut(
        naive.year,
        naive.month,
        naive.day,
        naive.hour,
        naive.minute,
        naive.second,
      );

  static String formatBeirutDateTime(
    DateTime storedUtc, {
    bool showSeconds = true,
  }) {
    final local = toBeirut(storedUtc);
    final pattern =
        showSeconds ? 'MMM d, yyyy · HH:mm:ss' : 'MMM d, yyyy · HH:mm';
    return DateFormat(pattern).format(local);
  }

  static String formatBeirutTime(DateTime storedUtc) {
    final local = toBeirut(storedUtc);
    return DateFormat('HH:mm:ss').format(local);
  }

  /// Inclusive UTC bounds for a calendar month in Beirut.
  static ({DateTime start, DateTime end}) beirutMonthRangeUtc(int year, int month) {
    final lastDay = DateTime(year, month + 1, 0).day;
    return (
      start: utcFromBeirut(year, month, 1),
      end: utcFromBeirut(year, month, lastDay, 23, 59, 59),
    );
  }

  static DateTime startOfMonth(DateTime date) =>
      DateTime(date.year, date.month, 1);

  static DateTime endOfMonth(DateTime date) =>
      DateTime(date.year, date.month + 1, 0, 23, 59, 59);

  static String monthLabel(DateTime date) =>
      DateFormat.yMMMM().format(date);

  static String shortDate(DateTime date) => DateFormat.MMMd().format(date);

  static List<DateTime> lastNMonths(int n) {
    final now = DateTime.now();
    return List.generate(n, (i) {
      final d = DateTime(now.year, now.month - i, 1);
      return d;
    }).reversed.toList();
  }
}
