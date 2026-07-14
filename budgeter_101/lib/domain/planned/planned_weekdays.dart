/// Bitmask for weekly planned-transaction days (Mon=bit0 … Sun=bit6).
library;

class PlannedWeekdays {
  PlannedWeekdays._();

  static const int monday = 1 << 0;
  static const int tuesday = 1 << 1;
  static const int wednesday = 1 << 2;
  static const int thursday = 1 << 3;
  static const int friday = 1 << 4;
  static const int saturday = 1 << 5;
  static const int sunday = 1 << 6;

  static const List<String> shortLabels = [
    'Mon',
    'Tue',
    'Wed',
    'Thu',
    'Fri',
    'Sat',
    'Sun',
  ];

  static int bitForWeekday(int weekday) => 1 << (weekday - 1);

  static int fromWeekdays(Iterable<int> weekdays) {
    var mask = 0;
    for (final w in weekdays) {
      mask |= bitForWeekday(w);
    }
    return mask;
  }

  static Set<int> toWeekdays(int mask) {
    final days = <int>{};
    for (var w = 1; w <= 7; w++) {
      if (mask & bitForWeekday(w) != 0) days.add(w);
    }
    return days;
  }

  /// [storedMask] 0 means legacy single-day from [startDate].
  static int effectiveMask(int storedMask, DateTime startDate) {
    if (storedMask != 0) return storedMask;
    return bitForWeekday(startDate.weekday);
  }

  static bool includes(int mask, int weekday) =>
      mask & bitForWeekday(weekday) != 0;

  static String formatShort(int mask) {
    final parts = <String>[];
    for (var w = 1; w <= 7; w++) {
      if (includes(mask, w)) parts.add(shortLabels[w - 1]);
    }
    return parts.join(', ');
  }
}
