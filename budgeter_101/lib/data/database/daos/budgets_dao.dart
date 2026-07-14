import 'package:drift/drift.dart';
import '../app_database.dart';
import '../tables/budget_periods.dart';
import '../tables/budget_lines.dart';
import '../tables/envelope_adjustments.dart';

part 'budgets_dao.g.dart';

class BudgetLineWithCategory {
  BudgetLineWithCategory({
    required this.line,
    required this.categoryName,
    required this.categoryColor,
    required this.categoryIcon,
  });

  final BudgetLine line;
  final String categoryName;
  final String categoryColor;
  final String categoryIcon;
}

@DriftAccessor(tables: [BudgetPeriods, BudgetLines, EnvelopeAdjustments])
class BudgetsDao extends DatabaseAccessor<AppDatabase>
    with _$BudgetsDaoMixin {
  BudgetsDao(super.db);

  Future<BudgetPeriod?> getPeriod(int year, int month) =>
      (select(budgetPeriods)
            ..where((p) => p.year.equals(year) & p.month.equals(month)))
          .getSingleOrNull();

  Stream<BudgetPeriod?> watchPeriod(int year, int month) =>
      (select(budgetPeriods)
            ..where((p) => p.year.equals(year) & p.month.equals(month)))
          .watchSingleOrNull();

  Future<int> createPeriod(BudgetPeriodsCompanion entry) =>
      into(budgetPeriods).insert(entry);

  Future<void> saveBudgetLines(
    int periodId,
    List<BudgetLinesCompanion> lines,
  ) async {
    await (delete(budgetLines)
          ..where((l) => l.budgetPeriodId.equals(periodId)))
        .go();
    await batch((b) {
      b.insertAll(budgetLines, lines);
    });
  }

  Future<List<BudgetLineWithCategory>> getLinesForPeriod(int periodId) async {
    final rows = await customSelect(
      '''
      SELECT bl.*,
        CASE WHEN p.name IS NOT NULL THEN p.name || ' › ' || c.name ELSE c.name END
          AS category_name,
        c.color AS category_color,
        c.icon AS category_icon
      FROM budget_lines bl
      JOIN categories c ON bl.category_id = c.id
      LEFT JOIN categories p ON c.parent_id = p.id
      WHERE bl.budget_period_id = ?
      ORDER BY COALESCE(p.sort_order, c.sort_order), c.sort_order, c.name
      ''',
      variables: [Variable.withInt(periodId)],
      readsFrom: {budgetLines, db.categories},
    ).get();

    return rows.map((row) {
      return BudgetLineWithCategory(
        line: BudgetLine(
          id: row.read<int>('id'),
          budgetPeriodId: row.read<int>('budget_period_id'),
          categoryId: row.read<int>('category_id'),
          monthlyLimitCents: row.read<int>('monthly_limit_cents'),
          envelopeAllocatedCents: row.read<int>('envelope_allocated_cents'),
          isEnvelopeMode: row.read<bool>('is_envelope_mode'),
        ),
        categoryName: row.read<String>('category_name'),
        categoryColor: row.read<String>('category_color'),
        categoryIcon: row.read<String>('category_icon'),
      );
    }).toList();
  }

  Stream<List<BudgetLineWithCategory>> watchLinesForPeriod(int periodId) {
    return customSelect(
      '''
      SELECT bl.*,
        CASE WHEN p.name IS NOT NULL THEN p.name || ' › ' || c.name ELSE c.name END
          AS category_name,
        c.color AS category_color,
        c.icon AS category_icon
      FROM budget_lines bl
      JOIN categories c ON bl.category_id = c.id
      LEFT JOIN categories p ON c.parent_id = p.id
      WHERE bl.budget_period_id = ?
      ORDER BY COALESCE(p.sort_order, c.sort_order), c.sort_order, c.name
      ''',
      variables: [Variable.withInt(periodId)],
      readsFrom: {budgetLines, db.categories},
    ).watch().map((rows) {
      return rows.map((row) {
        return BudgetLineWithCategory(
          line: BudgetLine(
            id: row.read<int>('id'),
            budgetPeriodId: row.read<int>('budget_period_id'),
            categoryId: row.read<int>('category_id'),
            monthlyLimitCents: row.read<int>('monthly_limit_cents'),
            envelopeAllocatedCents: row.read<int>('envelope_allocated_cents'),
            isEnvelopeMode: row.read<bool>('is_envelope_mode'),
          ),
          categoryName: row.read<String>('category_name'),
          categoryColor: row.read<String>('category_color'),
          categoryIcon: row.read<String>('category_icon'),
        );
      }).toList();
    });
  }

  Future<int> sumEnvelopeAllocations(int periodId) async {
    final result = await customSelect(
      '''
      SELECT COALESCE(SUM(envelope_allocated_cents), 0) AS s
      FROM budget_lines WHERE budget_period_id = ?
      ''',
      variables: [Variable.withInt(periodId)],
      readsFrom: {budgetLines},
    ).getSingle();
    return result.read<int>('s');
  }

  Future<void> moveEnvelopeMoney({
    required int periodId,
    required int fromCategoryId,
    required int toCategoryId,
    required int amountCents,
    String note = '',
  }) async {
    await transaction(() async {
      final fromLine = await (select(budgetLines)
            ..where((l) =>
                l.budgetPeriodId.equals(periodId) &
                l.categoryId.equals(fromCategoryId)))
          .getSingleOrNull();
      final toLine = await (select(budgetLines)
            ..where((l) =>
                l.budgetPeriodId.equals(periodId) &
                l.categoryId.equals(toCategoryId)))
          .getSingleOrNull();

      if (fromLine == null || toLine == null) {
        throw StateError('Budget lines not found for envelope move');
      }
      if (!fromLine.isEnvelopeMode || !toLine.isEnvelopeMode) {
        throw StateError('Both categories must be in envelope mode');
      }
      if (fromLine.envelopeAllocatedCents < amountCents) {
        throw StateError('Insufficient envelope balance');
      }

      await (update(budgetLines)..where((l) => l.id.equals(fromLine.id))).write(
        BudgetLinesCompanion(
          envelopeAllocatedCents: Value(
            fromLine.envelopeAllocatedCents - amountCents,
          ),
        ),
      );
      await (update(budgetLines)..where((l) => l.id.equals(toLine.id))).write(
        BudgetLinesCompanion(
          envelopeAllocatedCents: Value(
            toLine.envelopeAllocatedCents + amountCents,
          ),
        ),
      );

      await into(envelopeAdjustments).insert(
        EnvelopeAdjustmentsCompanion.insert(
          budgetPeriodId: periodId,
          fromCategoryId: fromCategoryId,
          toCategoryId: toCategoryId,
          amountCents: amountCents,
          note: Value(note),
          createdAt: Value(DateTime.now()),
        ),
      );
    });
  }

  Future<int> netEnvelopeAdjustmentsForCategory(
    int periodId,
    int categoryId,
  ) async {
    final inResult = await customSelect(
      '''
      SELECT COALESCE(SUM(amount_cents), 0) AS s FROM envelope_adjustments
      WHERE budget_period_id = ? AND to_category_id = ?
      ''',
      variables: [
        Variable.withInt(periodId),
        Variable.withInt(categoryId),
      ],
      readsFrom: {envelopeAdjustments},
    ).getSingle();
    final outResult = await customSelect(
      '''
      SELECT COALESCE(SUM(amount_cents), 0) AS s FROM envelope_adjustments
      WHERE budget_period_id = ? AND from_category_id = ?
      ''',
      variables: [
        Variable.withInt(periodId),
        Variable.withInt(categoryId),
      ],
      readsFrom: {envelopeAdjustments},
    ).getSingle();
    return inResult.read<int>('s') - outResult.read<int>('s');
  }
}
