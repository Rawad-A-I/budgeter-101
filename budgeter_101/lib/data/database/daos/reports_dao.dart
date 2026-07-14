import 'package:drift/drift.dart';
import '../../../core/date_utils.dart';
import '../app_database.dart';

part 'reports_dao.g.dart';

class CategorySpending {
  CategorySpending({
    required this.categoryId,
    required this.categoryName,
    required this.color,
    required this.totalCents,
  });

  final int categoryId;
  final String categoryName;
  final String color;
  final int totalCents;
}

class MonthIncomeExpense {
  MonthIncomeExpense({
    required this.year,
    required this.month,
    required this.incomeCents,
    required this.expenseCents,
  });

  final int year;
  final int month;
  final int incomeCents;
  final int expenseCents;
}

@DriftAccessor()
class ReportsDao extends DatabaseAccessor<AppDatabase>
    with _$ReportsDaoMixin {
  ReportsDao(super.db);

  Future<List<CategorySpending>> spendingByCategory(int year, int month) async {
    final range = AppDateUtils.beirutMonthRangeUtc(year, month);

    final rows = await customSelect(
      '''
      SELECT c.id AS category_id,
        CASE WHEN p.name IS NOT NULL THEN p.name || ' › ' || c.name ELSE c.name END
          AS category_name,
        c.color,
        COALESCE(SUM(t.amount_cents), 0) AS total_cents
      FROM categories c
      LEFT JOIN categories p ON c.parent_id = p.id
      LEFT JOIN transactions t ON t.category_id = c.id
        AND t.type = 'expense' AND t.date >= ? AND t.date <= ?
      WHERE c.type = 'expense' AND c.is_archived = 0
      GROUP BY c.id
      HAVING total_cents > 0
      ORDER BY total_cents DESC
      ''',
      variables: [
        Variable.withDateTime(range.start),
        Variable.withDateTime(range.end),
      ],
      readsFrom: {db.categories, db.transactions},
    ).get();

    return rows
        .map(
          (row) => CategorySpending(
            categoryId: row.read<int>('category_id'),
            categoryName: row.read<String>('category_name'),
            color: row.read<String>('color'),
            totalCents: row.read<int>('total_cents'),
          ),
        )
        .toList();
  }

  Future<List<MonthIncomeExpense>> incomeVsExpense(int months) async {
    final now = DateTime.now();
    final results = <MonthIncomeExpense>[];

    for (var i = months - 1; i >= 0; i--) {
      final d = DateTime(now.year, now.month - i);
      final year = d.year;
      final month = d.month;
      final range = AppDateUtils.beirutMonthRangeUtc(year, month);

      final income = await customSelect(
        '''
        SELECT COALESCE(SUM(amount_cents), 0) AS s FROM transactions
        WHERE type = 'income' AND date >= ? AND date <= ?
        ''',
        variables: [
          Variable.withDateTime(range.start),
          Variable.withDateTime(range.end),
        ],
        readsFrom: {db.transactions},
      ).getSingle();

      final expense = await customSelect(
        '''
        SELECT COALESCE(SUM(amount_cents), 0) AS s FROM transactions
        WHERE type = 'expense' AND date >= ? AND date <= ?
        ''',
        variables: [
          Variable.withDateTime(range.start),
          Variable.withDateTime(range.end),
        ],
        readsFrom: {db.transactions},
      ).getSingle();

      results.add(
        MonthIncomeExpense(
          year: year,
          month: month,
          incomeCents: income.read<int>('s'),
          expenseCents: expense.read<int>('s'),
        ),
      );
    }
    return results;
  }

  Future<int> categoryRollingAverage(
    int categoryId, {
    int months = 3,
  }) async {
    final now = DateTime.now();
    var total = 0;
    var count = 0;

    for (var i = 1; i <= months; i++) {
      final d = DateTime(now.year, now.month - i);
      final range = AppDateUtils.beirutMonthRangeUtc(d.year, d.month);

      final result = await customSelect(
        '''
        SELECT COALESCE(SUM(amount_cents), 0) AS s FROM transactions
        WHERE type = 'expense' AND category_id = ? AND date >= ? AND date <= ?
        ''',
        variables: [
          Variable.withInt(categoryId),
          Variable.withDateTime(range.start),
          Variable.withDateTime(range.end),
        ],
        readsFrom: {db.transactions},
      ).getSingle();

      total += result.read<int>('s');
      count++;
    }

    if (count == 0) return 0;
    return (total / count).round();
  }
}
