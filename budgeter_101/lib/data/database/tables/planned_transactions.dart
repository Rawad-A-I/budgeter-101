import 'package:drift/drift.dart';

import 'accounts.dart';
import 'categories.dart';
import 'transactions.dart';

/// Planned income/expense items for the Budget tab kanban workflow.
///
/// Legacy cap/envelope tables ([BudgetPeriods], [BudgetLines]) remain in the DB
/// for existing installs but are no longer used by the Budget tab UI.
class PlannedTransactions extends Table {
  IntColumn get id => integer().autoIncrement()();
  TextColumn get type => text()();
  IntColumn get amountCents => integer()();
  IntColumn get accountId => integer().references(Accounts, #id)();
  IntColumn get categoryId =>
      integer().nullable().references(Categories, #id)();
  TextColumn get title => text().withDefault(const Constant(''))();
  TextColumn get occurrence => text()();
  /// Bitmask Mon–Sun for weekly recurrence; 0 = legacy single day from [startDate].
  IntColumn get weekdaysMask =>
      integer().withDefault(const Constant(0))();
  DateTimeColumn get startDate => dateTime()();
  DateTimeColumn get endDate => dateTime().nullable()();
  TextColumn get stage => text().withDefault(const Constant('planned'))();
  TextColumn get lastCompletedPeriodKey => text().nullable()();
  IntColumn get linkedTransactionId =>
      integer().nullable().references(Transactions, #id)();
  DateTimeColumn get createdAt => dateTime().withDefault(currentDateAndTime)();
  DateTimeColumn get updatedAt => dateTime().withDefault(currentDateAndTime)();
}
