import 'package:flutter_test/flutter_test.dart';

import 'package:budgeter_101/core/date_utils.dart';

void main() {
  setUpAll(AppDateUtils.ensureInitialized);

  test('utcFromBeirut and toBeirut round-trip', () {
    final utc = AppDateUtils.utcFromBeirut(2026, 7, 6, 14, 30, 45);
    final beirut = AppDateUtils.toBeirut(utc);
    expect(beirut.year, 2026);
    expect(beirut.month, 7);
    expect(beirut.day, 6);
    expect(beirut.hour, 14);
    expect(beirut.minute, 30);
    expect(beirut.second, 45);
  });

  test('formatBeirutDateTime includes seconds', () {
    final utc = AppDateUtils.utcFromBeirut(2026, 1, 15, 9, 5, 3);
    final formatted = AppDateUtils.formatBeirutDateTime(utc);
    expect(formatted, contains('09:05:03'));
    expect(formatted, contains('2026'));
  });

  test('migrateNaiveToUtc treats components as Beirut local', () {
    final naive = DateTime(2026, 3, 1, 0, 0, 0);
    final utc = AppDateUtils.migrateNaiveToUtc(naive);
    final back = AppDateUtils.toBeirut(utc);
    expect(back.year, 2026);
    expect(back.month, 3);
    expect(back.day, 1);
    expect(back.hour, 0);
  });

  test('beirutMonthRangeUtc covers full calendar month', () {
    final range = AppDateUtils.beirutMonthRangeUtc(2026, 2);
    final startLocal = AppDateUtils.toBeirut(range.start);
    final endLocal = AppDateUtils.toBeirut(range.end);
    expect(startLocal.day, 1);
    expect(startLocal.month, 2);
    expect(endLocal.day, 28);
    expect(endLocal.hour, 23);
    expect(endLocal.minute, 59);
    expect(endLocal.second, 59);
  });
}
