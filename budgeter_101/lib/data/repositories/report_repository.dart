import '../database/app_database.dart';
import '../database/daos/reports_dao.dart';
import '../database/daos/transactions_dao.dart';
import '../../core/constants.dart';
import '../../core/currency_converter.dart';

class ReportRepository {
  ReportRepository(this._db);

  final AppDatabase _db;

  Future<List<CategorySpending>> spendingByCategory(
    int year,
    int month, {
    required CurrencyConverter converter,
  }) async {
    final amounts =
        await _db.transactionsDao.getAmountsForMonth(year, month, 'expense');
    final categories = await _db.categoriesDao
        .watchActiveByType(CategoryType.expense.value)
        .first;

    final totals = <int, int>{};
    for (final item in amounts) {
      final categoryId = item.categoryId;
      if (categoryId == null) continue;
      final converted = converter.convert(
        amountCents: item.amountCents,
        fromCode: item.currencyCode,
        toCode: converter.baseCurrencyCode,
        asOf: item.date,
      );
      totals[categoryId] = (totals[categoryId] ?? 0) + converted;
    }

    return categories
        .where((c) => (totals[c.id] ?? 0) > 0)
        .map(
          (c) => CategorySpending(
            categoryId: c.id,
            categoryName: c.name,
            color: c.color,
            totalCents: totals[c.id]!,
          ),
        )
        .toList()
      ..sort((a, b) => b.totalCents.compareTo(a.totalCents));
  }

  Future<List<MonthIncomeExpense>> incomeVsExpense({
    int months = AppConstants.incomeVsExpenseMonths,
    required CurrencyConverter converter,
  }) async {
    final now = DateTime.now();
    final results = <MonthIncomeExpense>[];

    for (var i = months - 1; i >= 0; i--) {
      final d = DateTime(now.year, now.month - i);
      final year = d.year;
      final month = d.month;

      final incomeItems =
          await _db.transactionsDao.getAmountsForMonth(year, month, 'income');
      final expenseItems =
          await _db.transactionsDao.getAmountsForMonth(year, month, 'expense');

      var income = 0;
      for (final item in incomeItems) {
        income += converter.convert(
          amountCents: item.amountCents,
          fromCode: item.currencyCode,
          toCode: converter.baseCurrencyCode,
          asOf: item.date,
        );
      }

      var expense = 0;
      for (final item in expenseItems) {
        expense += converter.convert(
          amountCents: item.amountCents,
          fromCode: item.currencyCode,
          toCode: converter.baseCurrencyCode,
          asOf: item.date,
        );
      }

      results.add(
        MonthIncomeExpense(
          year: year,
          month: month,
          incomeCents: income,
          expenseCents: expense,
        ),
      );
    }
    return results;
  }

  Future<int> categoryRollingAverage(
    int categoryId, {
    int months = AppConstants.rollingAverageMonths,
    required CurrencyConverter converter,
  }) async {
    final now = DateTime.now();
    var total = 0;
    var count = 0;

    for (var i = 1; i <= months; i++) {
      final d = DateTime(now.year, now.month - i);
      final amounts = await _db.transactionsDao.getAmountsForMonth(
        d.year,
        d.month,
        'expense',
      );
      var monthTotal = 0;
      for (final item in amounts) {
        if (item.categoryId != categoryId) continue;
        monthTotal += converter.convert(
          amountCents: item.amountCents,
          fromCode: item.currencyCode,
          toCode: converter.baseCurrencyCode,
          asOf: item.date,
        );
      }
      total += monthTotal;
      count++;
    }

    if (count == 0) return 0;
    return (total / count).round();
  }
}
