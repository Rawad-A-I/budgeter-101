import 'package:drift/drift.dart';
import '../app_database.dart';
import '../tables/transactions.dart';
import '../../../core/date_utils.dart';

part 'transactions_dao.g.dart';

class TransactionWithDetails {
  TransactionWithDetails({
    required this.transaction,
    this.accountName,
    this.categoryName,
    this.fromAccountName,
    this.toAccountName,
  });

  final Transaction transaction;
  final String? accountName;
  final String? categoryName;
  final String? fromAccountName;
  final String? toAccountName;
}

@DriftAccessor(tables: [Transactions])
class TransactionsDao extends DatabaseAccessor<AppDatabase>
    with _$TransactionsDaoMixin {
  TransactionsDao(super.db);

  Stream<List<Transaction>> watchRecent({int limit = 10, int? accountId}) {
    final query = select(transactions)
      ..orderBy([(t) => OrderingTerm.desc(t.date)])
      ..limit(limit);
    if (accountId != null) {
      query.where(
        (t) =>
            t.accountId.equals(accountId) |
            t.fromAccountId.equals(accountId) |
            t.toAccountId.equals(accountId),
      );
    }
    return query.watch();
  }

  Future<Transaction?> getById(int id) => (select(transactions)
        ..where((t) => t.id.equals(id)))
      .getSingleOrNull();

  Future<int> insertTransaction(TransactionsCompanion entry) =>
      into(transactions).insert(entry);

  Future<bool> updateTransaction(TransactionsCompanion entry) =>
      update(transactions).replace(entry);

  Future<int> deleteTransaction(int id) =>
      (delete(transactions)..where((t) => t.id.equals(id))).go();

  Future<List<TransactionWithDetails>> getTransactionsPage({
    required int offset,
    required int limit,
    int? accountId,
    int? categoryId,
    DateTime? startDate,
    DateTime? endDate,
    String? searchNote,
  }) async {
    final conditions = <String>[];
    final vars = <Variable>[];

    if (accountId != null) {
      conditions.add(
        '(t.account_id = ? OR t.from_account_id = ? OR t.to_account_id = ?)',
      );
      vars.addAll([
        Variable.withInt(accountId),
        Variable.withInt(accountId),
        Variable.withInt(accountId),
      ]);
    }
    if (categoryId != null) {
      conditions.add('t.category_id = ?');
      vars.add(Variable.withInt(categoryId));
    }
    if (startDate != null) {
      conditions.add('t.date >= ?');
      vars.add(Variable.withDateTime(startDate));
    }
    if (endDate != null) {
      conditions.add('t.date <= ?');
      vars.add(Variable.withDateTime(endDate));
    }
    if (searchNote != null && searchNote.isNotEmpty) {
      conditions.add('t.note LIKE ?');
      vars.add(Variable.withString('%$searchNote%'));
    }

    final where =
        conditions.isEmpty ? '' : 'WHERE ${conditions.join(' AND ')}';

    final rows = await customSelect(
      '''
      SELECT t.*,
        a.name AS account_name,
        CASE WHEN pc.name IS NOT NULL THEN pc.name || ' › ' || c.name ELSE c.name END
          AS category_name,
        fa.name AS from_account_name,
        ta.name AS to_account_name
      FROM transactions t
      LEFT JOIN accounts a ON t.account_id = a.id
      LEFT JOIN categories c ON t.category_id = c.id
      LEFT JOIN categories pc ON c.parent_id = pc.id
      LEFT JOIN accounts fa ON t.from_account_id = fa.id
      LEFT JOIN accounts ta ON t.to_account_id = ta.id
      $where
      ORDER BY t.date DESC, t.id DESC
      LIMIT ? OFFSET ?
      ''',
      variables: [...vars, Variable.withInt(limit), Variable.withInt(offset)],
      readsFrom: {
        transactions,
        db.accounts,
        db.categories,
      },
    ).get();

    return rows.map((row) {
      return TransactionWithDetails(
        transaction: Transaction(
          id: row.read<int>('id'),
          type: row.read<String>('type'),
          amountCents: row.read<int>('amount_cents'),
          date: row.read<DateTime>('date'),
          note: row.read<String>('note'),
          accountId: row.readNullable<int>('account_id'),
          categoryId: row.readNullable<int>('category_id'),
          fromAccountId: row.readNullable<int>('from_account_id'),
          toAccountId: row.readNullable<int>('to_account_id'),
          toAmountCents: row.readNullable<int>('to_amount_cents'),
          createdAt: row.read<DateTime>('created_at'),
          updatedAt: row.read<DateTime>('updated_at'),
        ),
        accountName: row.readNullable<String>('account_name'),
        categoryName: row.readNullable<String>('category_name'),
        fromAccountName: row.readNullable<String>('from_account_name'),
        toAccountName: row.readNullable<String>('to_account_name'),
      );
    }).toList();
  }

  Stream<int> watchTransactionCount({
    int? accountId,
    int? categoryId,
    DateTime? startDate,
    DateTime? endDate,
    String? searchNote,
  }) {
    final conditions = <String>[];
    final vars = <Variable>[];

    if (accountId != null) {
      conditions.add(
        '(account_id = ? OR from_account_id = ? OR to_account_id = ?)',
      );
      vars.addAll([
        Variable.withInt(accountId),
        Variable.withInt(accountId),
        Variable.withInt(accountId),
      ]);
    }
    if (categoryId != null) {
      conditions.add('category_id = ?');
      vars.add(Variable.withInt(categoryId));
    }
    if (startDate != null) {
      conditions.add('date >= ?');
      vars.add(Variable.withDateTime(startDate));
    }
    if (endDate != null) {
      conditions.add('date <= ?');
      vars.add(Variable.withDateTime(endDate));
    }
    if (searchNote != null && searchNote.isNotEmpty) {
      conditions.add('note LIKE ?');
      vars.add(Variable.withString('%$searchNote%'));
    }

    final where =
        conditions.isEmpty ? '' : 'WHERE ${conditions.join(' AND ')}';

    return customSelect(
      'SELECT COUNT(*) AS c FROM transactions $where',
      variables: vars,
      readsFrom: {transactions},
    ).watchSingle().map((row) => row.read<int>('c'));
  }

  Future<int> sumIncomeForMonth(int year, int month) async {
    final range = AppDateUtils.beirutMonthRangeUtc(year, month);
    final result = await customSelect(
      '''
      SELECT COALESCE(SUM(amount_cents), 0) AS s FROM transactions
      WHERE type = 'income' AND date >= ? AND date <= ?
      ''',
      variables: [
        Variable.withDateTime(range.start),
        Variable.withDateTime(range.end),
      ],
      readsFrom: {transactions},
    ).getSingle();
    return result.read<int>('s');
  }

  Future<int> sumExpenseForCategoryInMonth(
    int categoryId,
    int year,
    int month,
  ) async {
    final range = AppDateUtils.beirutMonthRangeUtc(year, month);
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
      readsFrom: {transactions},
    ).getSingle();
    return result.read<int>('s');
  }

  Future<List<TransactionAmountWithCurrency>> getAmountsForMonth(
    int year,
    int month,
    String type,
  ) async {
    final range = AppDateUtils.beirutMonthRangeUtc(year, month);
    final rows = await customSelect(
      '''
      SELECT t.amount_cents, a.currency_code, t.category_id, t.date
      FROM transactions t
      LEFT JOIN accounts a ON t.account_id = a.id
      WHERE t.type = ? AND t.date >= ? AND t.date <= ?
      ''',
      variables: [
        Variable.withString(type),
        Variable.withDateTime(range.start),
        Variable.withDateTime(range.end),
      ],
      readsFrom: {transactions, db.accounts},
    ).get();

    return rows
        .map(
          (row) => TransactionAmountWithCurrency(
            amountCents: row.read<int>('amount_cents'),
            currencyCode: row.readNullable<String>('currency_code') ?? 'USD',
            categoryId: row.readNullable<int>('category_id'),
            date: row.read<DateTime>('date'),
          ),
        )
        .toList();
  }
}

class TransactionAmountWithCurrency {
  TransactionAmountWithCurrency({
    required this.amountCents,
    required this.currencyCode,
    required this.categoryId,
    required this.date,
  });

  final int amountCents;
  final String currencyCode;
  final int? categoryId;
  final DateTime date;
}
