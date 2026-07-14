import 'package:drift/drift.dart';

import '../database/app_database.dart';
import '../database/daos/transactions_dao.dart';
import '../../core/constants.dart';
import '../../domain/models/transaction_filter.dart';

class TransactionRepository {
  TransactionRepository(this._db);

  final AppDatabase _db;

  Stream<List<Transaction>> watchRecent({
    int limit = AppConstants.recentTransactionLimit,
    int? accountId,
  }) =>
      _db.transactionsDao.watchRecent(limit: limit, accountId: accountId);

  Future<Transaction?> getById(int id) => _db.transactionsDao.getById(id);

  Future<List<TransactionWithDetails>> getPage({
    required int page,
    TransactionFilter filter = const TransactionFilter(),
  }) {
    return _db.transactionsDao.getTransactionsPage(
      offset: page * AppConstants.transactionPageSize,
      limit: AppConstants.transactionPageSize,
      accountId: filter.accountId,
      categoryId: filter.categoryId,
      startDate: filter.startDate,
      endDate: filter.endDate,
      searchNote: filter.searchNote,
    );
  }

  Stream<int> watchCount({TransactionFilter filter = const TransactionFilter()}) =>
      _db.transactionsDao.watchTransactionCount(
        accountId: filter.accountId,
        categoryId: filter.categoryId,
        startDate: filter.startDate,
        endDate: filter.endDate,
        searchNote: filter.searchNote,
      );

  Future<int> createTransaction({
    required TransactionType type,
    required int amountCents,
    required DateTime date,
    String note = '',
    int? accountId,
    int? categoryId,
    int? fromAccountId,
    int? toAccountId,
    int? toAmountCents,
  }) {
    _validate(
      type: type,
      amountCents: amountCents,
      accountId: accountId,
      categoryId: categoryId,
      fromAccountId: fromAccountId,
      toAccountId: toAccountId,
      toAmountCents: toAmountCents,
    );
    final now = DateTime.now();
    return _db.transactionsDao.insertTransaction(
      TransactionsCompanion.insert(
        type: type.value,
        amountCents: amountCents,
        date: date,
        note: Value(note),
        accountId: Value(accountId),
        categoryId: Value(categoryId),
        fromAccountId: Value(fromAccountId),
        toAccountId: Value(toAccountId),
        toAmountCents: Value(toAmountCents),
        createdAt: Value(now),
        updatedAt: Value(now),
      ),
    );
  }

  Future<bool> updateTransaction(Transaction txn) {
    _validate(
      type: TransactionType.fromString(txn.type),
      amountCents: txn.amountCents,
      accountId: txn.accountId,
      categoryId: txn.categoryId,
      fromAccountId: txn.fromAccountId,
      toAccountId: txn.toAccountId,
      toAmountCents: txn.toAmountCents,
    );
    return _db.transactionsDao.updateTransaction(
      TransactionsCompanion(
        id: Value(txn.id),
        type: Value(txn.type),
        amountCents: Value(txn.amountCents),
        date: Value(txn.date),
        note: Value(txn.note),
        accountId: Value(txn.accountId),
        categoryId: Value(txn.categoryId),
        fromAccountId: Value(txn.fromAccountId),
        toAccountId: Value(txn.toAccountId),
        toAmountCents: Value(txn.toAmountCents),
        createdAt: Value(txn.createdAt),
        updatedAt: Value(DateTime.now()),
      ),
    );
  }

  Future<int> deleteTransaction(int id) =>
      _db.transactionsDao.deleteTransaction(id);

  void _validate({
    required TransactionType type,
    required int amountCents,
    int? accountId,
    int? categoryId,
    int? fromAccountId,
    int? toAccountId,
    int? toAmountCents,
  }) {
    if (amountCents <= 0) {
      throw ArgumentError('Amount must be positive');
    }
    switch (type) {
      case TransactionType.income:
      case TransactionType.expense:
        if (accountId == null) throw ArgumentError('Account required');
        if (categoryId == null) throw ArgumentError('Category required');
      case TransactionType.transfer:
        if (fromAccountId == null || toAccountId == null) {
          throw ArgumentError('Both accounts required for transfer');
        }
        if (fromAccountId == toAccountId) {
          throw ArgumentError('Transfer accounts must differ');
        }
        if (categoryId != null) {
          throw ArgumentError('Transfers cannot have a category');
        }
        if (toAmountCents != null && toAmountCents <= 0) {
          throw ArgumentError('Received amount must be positive');
        }
    }
  }
}
