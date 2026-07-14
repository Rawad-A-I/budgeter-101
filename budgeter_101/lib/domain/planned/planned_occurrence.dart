/// Occurrence and kanban stage logic for planned transactions.

library;



import 'planned_weekdays.dart';



enum PlannedOccurrence {

  weekly('weekly'),

  monthly('monthly'),

  once('once');



  const PlannedOccurrence(this.value);

  final String value;



  static PlannedOccurrence fromString(String raw) {

    return PlannedOccurrence.values.firstWhere(

      (o) => o.value == raw,

      orElse: () => PlannedOccurrence.once,

    );

  }



  String get label {

    switch (this) {

      case PlannedOccurrence.weekly:

        return 'Weekly';

      case PlannedOccurrence.monthly:

        return 'Monthly';

      case PlannedOccurrence.once:

        return 'One-time';

    }

  }

}



enum PlannedStage {

  planned('planned'),

  due('due'),

  done('done');



  const PlannedStage(this.value);

  final String value;



  static PlannedStage fromString(String raw) {

    return PlannedStage.values.firstWhere(

      (s) => s.value == raw,

      orElse: () => PlannedStage.planned,

    );

  }



  String get label {

    switch (this) {

      case PlannedStage.planned:

        return 'Planned';

      case PlannedStage.due:

        return 'Due';

      case PlannedStage.done:

        return 'Done';

    }

  }

}



class PlannedOccurrenceLogic {

  static DateTime dateOnly(DateTime d) => DateTime(d.year, d.month, d.day);



  static DateTime startOfMonth(DateTime d) => DateTime(d.year, d.month, 1);



  static DateTime endOfMonth(DateTime d) =>

      DateTime(d.year, d.month + 1, 0);



  static bool isActiveOnDate({

    required PlannedOccurrence occurrence,

    required DateTime startDate,

    DateTime? endDate,

    required DateTime onDate,

    int weekdaysMask = 0,

  }) {

    final day = dateOnly(onDate);

    final start = dateOnly(startDate);

    if (day.isBefore(start)) return false;

    if (endDate != null && day.isAfter(dateOnly(endDate))) return false;



    switch (occurrence) {

      case PlannedOccurrence.once:

        return day == start;

      case PlannedOccurrence.monthly:

        return true;

      case PlannedOccurrence.weekly:

        final mask = PlannedWeekdays.effectiveMask(weekdaysMask, startDate);

        return PlannedWeekdays.includes(mask, day.weekday);

    }

  }



  static bool occursInMonth({

    required PlannedOccurrence occurrence,

    required DateTime startDate,

    DateTime? endDate,

    required int year,

    required int month,

    int weekdaysMask = 0,

  }) {

    return occurrenceDatesInMonth(

      occurrence: occurrence,

      startDate: startDate,

      endDate: endDate,

      year: year,

      month: month,

      weekdaysMask: weekdaysMask,

    ).isNotEmpty;

  }



  static List<DateTime> occurrenceDatesInMonth({

    required PlannedOccurrence occurrence,

    required DateTime startDate,

    DateTime? endDate,

    required int year,

    required int month,

    int weekdaysMask = 0,

  }) {

    final monthStart = DateTime(year, month, 1);

    final monthEnd = endOfMonth(monthStart);

    final start = dateOnly(startDate);

    if (monthEnd.isBefore(start)) return [];

    if (endDate != null && monthStart.isAfter(dateOnly(endDate))) {

      return [];

    }



    switch (occurrence) {

      case PlannedOccurrence.once:

        if (start.year == year && start.month == month) return [start];

        return [];

      case PlannedOccurrence.monthly:

        if (monthStart.isBefore(DateTime(start.year, start.month, 1))) {

          return [];

        }

        final lastDay = monthEnd.day;

        final day = start.day.clamp(1, lastDay);

        return [DateTime(year, month, day)];

      case PlannedOccurrence.weekly:

        final mask = PlannedWeekdays.effectiveMask(weekdaysMask, startDate);

        final dates = <DateTime>[];

        var cursor = monthStart;

        while (!cursor.isAfter(monthEnd)) {

          if (PlannedWeekdays.includes(mask, cursor.weekday) &&

              isActiveOnDate(

                occurrence: occurrence,

                startDate: startDate,

                endDate: endDate,

                onDate: cursor,

                weekdaysMask: weekdaysMask,

              )) {

            dates.add(dateOnly(cursor));

          }

          cursor = cursor.add(const Duration(days: 1));

        }

        return dates;

    }

  }



  static DateTime occurrenceDateInMonth({

    required PlannedOccurrence occurrence,

    required DateTime startDate,

    required int year,

    required int month,

    int weekdaysMask = 0,

  }) {

    final dates = occurrenceDatesInMonth(

      occurrence: occurrence,

      startDate: startDate,

      year: year,

      month: month,

      weekdaysMask: weekdaysMask,

    );

    if (dates.isEmpty) {

      return DateTime(year, month, 1);

    }

    return dates.first;

  }



  static String periodKey({

    required PlannedOccurrence occurrence,

    required DateTime startDate,

    required int year,

    required int month,

    int weekdaysMask = 0,

    DateTime? occurrenceDate,

  }) {

    switch (occurrence) {

      case PlannedOccurrence.once:

        final d = dateOnly(startDate);

        return 'once:${d.year}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';

      case PlannedOccurrence.monthly:

        return 'monthly:$year-${month.toString().padLeft(2, '0')}';

      case PlannedOccurrence.weekly:

        final occ = occurrenceDate ??

            occurrenceDateInMonth(

              occurrence: occurrence,

              startDate: startDate,

              year: year,

              month: month,

              weekdaysMask: weekdaysMask,

            );

        final week = _isoWeekNumber(occ);

        return 'weekly:${occ.year}-W${week.toString().padLeft(2, '0')}-${occ.weekday}';

    }

  }



  static int _isoWeekNumber(DateTime date) {

    final thursday = date.add(Duration(days: 4 - date.weekday));

    final yearStart = DateTime(thursday.year, 1, 1);

    return ((thursday.difference(yearStart).inDays) / 7).ceil();

  }



  static bool isDueInMonth({

    required PlannedOccurrence occurrence,

    required DateTime startDate,

    DateTime? endDate,

    required int year,

    required int month,

    DateTime? asOf,

    int weekdaysMask = 0,

    DateTime? occurrenceDate,

  }) {

    final occ = occurrenceDate ??

        occurrenceDateInMonth(

          occurrence: occurrence,

          startDate: startDate,

          year: year,

          month: month,

          weekdaysMask: weekdaysMask,

        );

    if (!occursInMonth(

      occurrence: occurrence,

      startDate: startDate,

      endDate: endDate,

      year: year,

      month: month,

      weekdaysMask: weekdaysMask,

    )) {

      return false;

    }

    final today = dateOnly(asOf ?? DateTime.now());

    return !occ.isAfter(today);

  }



  static PlannedStage resolveDisplayStage({

    required PlannedStage storedStage,

    required String? lastCompletedPeriodKey,

    required String currentPeriodKey,

    required bool dueInMonth,

  }) {

    if (lastCompletedPeriodKey == currentPeriodKey) {

      return PlannedStage.done;

    }

    if (storedStage == PlannedStage.done &&

        lastCompletedPeriodKey != null &&

        lastCompletedPeriodKey != currentPeriodKey) {

      return dueInMonth ? PlannedStage.due : PlannedStage.planned;

    }

    if (storedStage == PlannedStage.planned && dueInMonth) {

      return PlannedStage.due;

    }

    return storedStage;

  }

}


