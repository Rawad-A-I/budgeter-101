import 'package:drift/drift.dart';
import 'budget_periods.dart';
import 'categories.dart';

class BudgetLines extends Table {
  IntColumn get id => integer().autoIncrement()();
  IntColumn get budgetPeriodId =>
      integer().references(BudgetPeriods, #id, onDelete: KeyAction.cascade)();
  IntColumn get categoryId => integer().references(Categories, #id)();
  IntColumn get monthlyLimitCents => integer().withDefault(const Constant(0))();
  IntColumn get envelopeAllocatedCents =>
      integer().withDefault(const Constant(0))();
  BoolColumn get isEnvelopeMode =>
      boolean().withDefault(const Constant(false))();
}
