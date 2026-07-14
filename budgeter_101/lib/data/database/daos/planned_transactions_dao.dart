import 'package:drift/drift.dart';

import '../../../domain/planned/planned_occurrence.dart';
import '../app_database.dart';
import '../tables/planned_transactions.dart';

part 'planned_transactions_dao.g.dart';

class PlannedTransactionRow {
  PlannedTransactionRow({
    required this.item,
    required this.accountName,
    required this.accountCurrencyCode,
    this.categoryName,
    this.categoryColor,
  });

  final PlannedTransaction item;
  final String accountName;
  final String accountCurrencyCode;
  final String? categoryName;
  final String? categoryColor;
}

@DriftAccessor(tables: [PlannedTransactions])
class PlannedTransactionsDao extends DatabaseAccessor<AppDatabase>
    with _$PlannedTransactionsDaoMixin {
  PlannedTransactionsDao(super.db);

  Future<int> insertItem(PlannedTransactionsCompanion entry) =>
      into(plannedTransactions).insert(entry);

  Future<void> updateItem(PlannedTransaction entry) =>
      update(plannedTransactions).replace(entry);

  Future<PlannedTransaction?> getById(int id) =>
      (select(plannedTransactions)..where((t) => t.id.equals(id)))
          .getSingleOrNull();

  Future<void> deleteById(int id) =>
      (delete(plannedTransactions)..where((t) => t.id.equals(id))).go();

  Future<void> updateStage(int id, String stage, {String? periodKey}) {
    return (update(plannedTransactions)..where((t) => t.id.equals(id))).write(
      PlannedTransactionsCompanion(
        stage: Value(stage),
        lastCompletedPeriodKey: stage == PlannedStage.done.value
            ? Value(periodKey)
            : Value(null),
        updatedAt: Value(DateTime.now()),
      ),
    );
  }

  Stream<List<PlannedTransactionRow>> watchAllWithDetails() {
    return customSelect(
      '''
      SELECT pt.*,
        a.name AS account_name,
        a.currency_code AS account_currency_code,
        CASE WHEN p.name IS NOT NULL THEN p.name || ' › ' || c.name ELSE c.name END
          AS category_name,
        c.color AS category_color
      FROM planned_transactions pt
      JOIN accounts a ON pt.account_id = a.id
      LEFT JOIN categories c ON pt.category_id = c.id
      LEFT JOIN categories p ON c.parent_id = p.id
      ORDER BY pt.updated_at DESC
      ''',
      readsFrom: {plannedTransactions, db.accounts, db.categories},
    ).watch().map(_mapRows);
  }

  Future<List<PlannedTransactionRow>> getAllWithDetails() async {
    final rows = await customSelect(
      '''
      SELECT pt.*,
        a.name AS account_name,
        a.currency_code AS account_currency_code,
        CASE WHEN p.name IS NOT NULL THEN p.name || ' › ' || c.name ELSE c.name END
          AS category_name,
        c.color AS category_color
      FROM planned_transactions pt
      JOIN accounts a ON pt.account_id = a.id
      LEFT JOIN categories c ON pt.category_id = c.id
      LEFT JOIN categories p ON c.parent_id = p.id
      ORDER BY pt.updated_at DESC
      ''',
      readsFrom: {plannedTransactions, db.accounts, db.categories},
    ).get();
    return _mapRows(rows);
  }

  List<PlannedTransactionRow> _mapRows(List<QueryRow> rows) {
    return rows.map((row) {
      return PlannedTransactionRow(
        item: PlannedTransaction(
          id: row.read<int>('id'),
          type: row.read<String>('type'),
          amountCents: row.read<int>('amount_cents'),
          accountId: row.read<int>('account_id'),
          categoryId: row.read<int?>('category_id'),
          title: row.read<String>('title'),
          occurrence: row.read<String>('occurrence'),
          weekdaysMask: row.read<int>('weekdays_mask'),
          startDate: row.read<DateTime>('start_date'),
          endDate: row.read<DateTime?>('end_date'),
          stage: row.read<String>('stage'),
          lastCompletedPeriodKey: row.read<String?>('last_completed_period_key'),
          linkedTransactionId: row.read<int?>('linked_transaction_id'),
          createdAt: row.read<DateTime>('created_at'),
          updatedAt: row.read<DateTime>('updated_at'),
        ),
        accountName: row.read<String>('account_name'),
        accountCurrencyCode: row.read<String>('account_currency_code'),
        categoryName: row.read<String?>('category_name'),
        categoryColor: row.read<String?>('category_color'),
      );
    }).toList();
  }
}
