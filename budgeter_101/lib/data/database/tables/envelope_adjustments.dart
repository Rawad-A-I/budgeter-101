import 'package:drift/drift.dart';
import 'budget_periods.dart';
import 'categories.dart';

class EnvelopeAdjustments extends Table {
  IntColumn get id => integer().autoIncrement()();
  IntColumn get budgetPeriodId =>
      integer().references(BudgetPeriods, #id, onDelete: KeyAction.cascade)();
  IntColumn get fromCategoryId => integer().references(Categories, #id)();
  IntColumn get toCategoryId => integer().references(Categories, #id)();
  IntColumn get amountCents => integer()();
  TextColumn get note => text().withDefault(const Constant(''))();
  DateTimeColumn get createdAt => dateTime().withDefault(currentDateAndTime)();
}
