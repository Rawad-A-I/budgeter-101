import 'package:drift/drift.dart';

import '../database/app_database.dart';
import '../database/daos/budgets_dao.dart';
import '../../core/constants.dart';
import '../../core/currency_converter.dart';
import '../../domain/models/budget_line_status.dart';

class BudgetRepository {
  BudgetRepository(this._db);

  final AppDatabase _db;

  Future<BudgetPeriod?> getPeriod(int year, int month) =>
      _db.budgetsDao.getPeriod(year, month);

  Stream<BudgetPeriod?> watchPeriod(int year, int month) =>
      _db.budgetsDao.watchPeriod(year, month);

  Future<int> createMonthlyPlan({
    required int year,
    required int month,
    required List<BudgetLineDraft> lines,
  }) async {
    final existing = await getPeriod(year, month);
    int periodId;
    if (existing != null) {
      periodId = existing.id;
    } else {
      periodId = await _db.budgetsDao.createPeriod(
        BudgetPeriodsCompanion.insert(
          year: year,
          month: month,
          createdAt: Value(DateTime.now()),
        ),
      );
    }

    final companions = lines.map((draft) {
      final envelopeMode = draft.isEnvelopeMode && draft.envelopeAllocatedCents > 0;
      return BudgetLinesCompanion.insert(
        budgetPeriodId: periodId,
        categoryId: draft.categoryId,
        monthlyLimitCents: Value(draft.monthlyLimitCents),
        envelopeAllocatedCents: Value(
          envelopeMode ? draft.envelopeAllocatedCents : 0,
        ),
        isEnvelopeMode: Value(envelopeMode),
      );
    }).toList();

    await _db.budgetsDao.saveBudgetLines(periodId, companions);
    return periodId;
  }

  Future<List<BudgetLineStatus>> getLineStatuses(
    int year,
    int month, {
    required CurrencyConverter converter,
  }) async {
    final period = await getPeriod(year, month);
    if (period == null) return [];

    final lines = await _db.budgetsDao.getLinesForPeriod(period.id);
    final income = await getIncomeForMonth(year, month, converter: converter);
    final allocated = await _db.budgetsDao.sumEnvelopeAllocations(period.id);

    final statuses = <BudgetLineStatus>[];
    for (final item in lines) {
      final spent = await _sumExpenseForCategory(
        item.line.categoryId,
        year,
        month,
        converter: converter,
      );
      final netAdj = await _db.budgetsDao.netEnvelopeAdjustmentsForCategory(
        period.id,
        item.line.categoryId,
      );

      final effectiveEnvelope = item.line.isEnvelopeMode
          ? item.line.envelopeAllocatedCents + netAdj
          : 0;
      final limit = item.line.isEnvelopeMode
          ? effectiveEnvelope
          : item.line.monthlyLimitCents;

      statuses.add(
        BudgetLineStatus(
          lineId: item.line.id,
          categoryId: item.line.categoryId,
          categoryName: item.categoryName,
          categoryColor: item.categoryColor,
          categoryIcon: item.categoryIcon,
          isEnvelopeMode: item.line.isEnvelopeMode,
          monthlyLimitCents: item.line.monthlyLimitCents,
          envelopeAllocatedCents: effectiveEnvelope,
          spentCents: spent,
          effectiveLimitCents: limit > 0 ? limit : item.line.monthlyLimitCents,
          periodIncomeCents: income,
          totalAllocatedCents: allocated,
        ),
      );
    }
    return statuses;
  }

  Stream<List<BudgetLineWithCategory>> watchLines(int year, int month) {
    return _db.budgetsDao.watchPeriod(year, month).asyncExpand((period) {
      if (period == null) return Stream.value(<BudgetLineWithCategory>[]);
      return _db.budgetsDao.watchLinesForPeriod(period.id);
    });
  }

  Future<void> moveEnvelopeMoney({
    required int year,
    required int month,
    required int fromCategoryId,
    required int toCategoryId,
    required int amountCents,
    String note = '',
  }) async {
    final period = await getPeriod(year, month);
    if (period == null) throw StateError('No budget period');
    await _db.budgetsDao.moveEnvelopeMoney(
      periodId: period.id,
      fromCategoryId: fromCategoryId,
      toCategoryId: toCategoryId,
      amountCents: amountCents,
      note: note,
    );
  }

  Future<int> getIncomeForMonth(
    int year,
    int month, {
    required CurrencyConverter converter,
  }) async {
    final amounts =
        await _db.transactionsDao.getAmountsForMonth(year, month, 'income');
    var total = 0;
    for (final item in amounts) {
      total += converter.convert(
        amountCents: item.amountCents,
        fromCode: item.currencyCode,
        toCode: converter.baseCurrencyCode,
        asOf: item.date,
      );
    }
    return total;
  }

  Future<int> _sumExpenseForCategory(
    int categoryId,
    int year,
    int month, {
    required CurrencyConverter converter,
  }) async {
    final amounts =
        await _db.transactionsDao.getAmountsForMonth(year, month, 'expense');
    var total = 0;
    for (final item in amounts) {
      if (item.categoryId != categoryId) continue;
      total += converter.convert(
        amountCents: item.amountCents,
        fromCode: item.currencyCode,
        toCode: converter.baseCurrencyCode,
        asOf: item.date,
      );
    }
    return total;
  }

  Future<int> getIncomeForMonthLegacy(int year, int month) =>
      _db.transactionsDao.sumIncomeForMonth(year, month);

  Future<int> getTotalEnvelopeAllocated(int year, int month) async {
    final period = await getPeriod(year, month);
    if (period == null) return 0;
    return _db.budgetsDao.sumEnvelopeAllocations(period.id);
  }
}

class BudgetLineDraft {
  BudgetLineDraft({
    required this.categoryId,
    required this.monthlyLimitCents,
    this.isEnvelopeMode = false,
    this.envelopeAllocatedCents = 0,
  });

  final int categoryId;
  final int monthlyLimitCents;
  final bool isEnvelopeMode;
  final int envelopeAllocatedCents;
}
