// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'budgets_dao.dart';

// ignore_for_file: type=lint
mixin _$BudgetsDaoMixin on DatabaseAccessor<AppDatabase> {
  $BudgetPeriodsTable get budgetPeriods => attachedDatabase.budgetPeriods;
  $BudgetLinesTable get budgetLines => attachedDatabase.budgetLines;
  $EnvelopeAdjustmentsTable get envelopeAdjustments =>
      attachedDatabase.envelopeAdjustments;
  BudgetsDaoManager get managers => BudgetsDaoManager(this);
}

class BudgetsDaoManager {
  final _$BudgetsDaoMixin _db;
  BudgetsDaoManager(this._db);
  $$BudgetPeriodsTableTableManager get budgetPeriods =>
      $$BudgetPeriodsTableTableManager(_db.attachedDatabase, _db.budgetPeriods);
  $$BudgetLinesTableTableManager get budgetLines =>
      $$BudgetLinesTableTableManager(_db.attachedDatabase, _db.budgetLines);
  $$EnvelopeAdjustmentsTableTableManager get envelopeAdjustments =>
      $$EnvelopeAdjustmentsTableTableManager(
          _db.attachedDatabase, _db.envelopeAdjustments);
}
