// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'planned_transactions_dao.dart';

// ignore_for_file: type=lint
mixin _$PlannedTransactionsDaoMixin on DatabaseAccessor<AppDatabase> {
  $PlannedTransactionsTable get plannedTransactions =>
      attachedDatabase.plannedTransactions;
  PlannedTransactionsDaoManager get managers =>
      PlannedTransactionsDaoManager(this);
}

class PlannedTransactionsDaoManager {
  final _$PlannedTransactionsDaoMixin _db;
  PlannedTransactionsDaoManager(this._db);
  $$PlannedTransactionsTableTableManager get plannedTransactions =>
      $$PlannedTransactionsTableTableManager(
          _db.attachedDatabase, _db.plannedTransactions);
}
