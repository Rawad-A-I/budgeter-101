import 'package:flutter_test/flutter_test.dart';

import 'package:budgeter_101/domain/planned/planned_occurrence.dart';
import 'package:budgeter_101/domain/planned/planned_weekdays.dart';

void main() {
  group('PlannedOccurrenceLogic.occursInMonth', () {
    test('once appears only in its month', () {
      final start = DateTime(2026, 3, 15);
      expect(
        PlannedOccurrenceLogic.occursInMonth(
          occurrence: PlannedOccurrence.once,
          startDate: start,
          year: 2026,
          month: 3,
        ),
        isTrue,
      );
      expect(
        PlannedOccurrenceLogic.occursInMonth(
          occurrence: PlannedOccurrence.once,
          startDate: start,
          year: 2026,
          month: 4,
        ),
        isFalse,
      );
    });

    test('monthly appears from start month onward', () {
      final start = DateTime(2026, 2, 10);
      expect(
        PlannedOccurrenceLogic.occursInMonth(
          occurrence: PlannedOccurrence.monthly,
          startDate: start,
          year: 2026,
          month: 1,
        ),
        isFalse,
      );
      expect(
        PlannedOccurrenceLogic.occursInMonth(
          occurrence: PlannedOccurrence.monthly,
          startDate: start,
          year: 2026,
          month: 6,
        ),
        isTrue,
      );
    });

    test('weekly appears when weekday occurs in month', () {
      final start = DateTime(2026, 1, 7); // Wednesday
      expect(
        PlannedOccurrenceLogic.occursInMonth(
          occurrence: PlannedOccurrence.weekly,
          startDate: start,
          year: 2026,
          month: 1,
        ),
        isTrue,
      );
    });

    test('respects end date', () {
      final start = DateTime(2026, 1, 1);
      final end = DateTime(2026, 2, 15);
      expect(
        PlannedOccurrenceLogic.occursInMonth(
          occurrence: PlannedOccurrence.monthly,
          startDate: start,
          endDate: end,
          year: 2026,
          month: 3,
        ),
        isFalse,
      );
    });
  });

  group('PlannedOccurrenceLogic.periodKey', () {
    test('monthly key encodes year-month', () {
      expect(
        PlannedOccurrenceLogic.periodKey(
          occurrence: PlannedOccurrence.monthly,
          startDate: DateTime(2026, 1, 5),
          year: 2026,
          month: 7,
        ),
        'monthly:2026-07',
      );
    });

    test('weekly key includes weekday', () {
      final mon = DateTime(2026, 7, 6);
      expect(
        PlannedOccurrenceLogic.periodKey(
          occurrence: PlannedOccurrence.weekly,
          startDate: DateTime(2026, 1, 5),
          year: 2026,
          month: 7,
          weekdaysMask: PlannedWeekdays.monday,
          occurrenceDate: mon,
        ),
        'weekly:2026-W28-1',
      );
    });
  });

  group('PlannedOccurrenceLogic.occurrenceDatesInMonth', () {
    test('weekly multi-day returns each weekday in month', () {
      final start = DateTime(2026, 7, 1);
      final mask = PlannedWeekdays.monday |
          PlannedWeekdays.wednesday |
          PlannedWeekdays.friday;
      final dates = PlannedOccurrenceLogic.occurrenceDatesInMonth(
        occurrence: PlannedOccurrence.weekly,
        startDate: start,
        year: 2026,
        month: 7,
        weekdaysMask: mask,
      );
      expect(dates, isNotEmpty);
      expect(
        dates.every((d) => [1, 3, 5].contains(d.weekday)),
        isTrue,
      );
      expect(dates.length, 14);
    });
  });

  group('PlannedOccurrenceLogic.resolveDisplayStage', () {
    test('completed period shows done', () {
      expect(
        PlannedOccurrenceLogic.resolveDisplayStage(
          storedStage: PlannedStage.planned,
          lastCompletedPeriodKey: 'monthly:2026-07',
          currentPeriodKey: 'monthly:2026-07',
          dueInMonth: true,
        ),
        PlannedStage.done,
      );
    });

    test('new period resets done to due when due', () {
      expect(
        PlannedOccurrenceLogic.resolveDisplayStage(
          storedStage: PlannedStage.done,
          lastCompletedPeriodKey: 'monthly:2026-06',
          currentPeriodKey: 'monthly:2026-07',
          dueInMonth: true,
        ),
        PlannedStage.due,
      );
    });

    test('planned auto-promotes to due when due in month', () {
      expect(
        PlannedOccurrenceLogic.resolveDisplayStage(
          storedStage: PlannedStage.planned,
          lastCompletedPeriodKey: null,
          currentPeriodKey: 'monthly:2026-07',
          dueInMonth: true,
        ),
        PlannedStage.due,
      );
    });
  });
}
