import 'dart:io';

import 'package:drift/drift.dart';
import 'package:drift/native.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

import '../../core/date_utils.dart';
import 'daos/accounts_dao.dart';
import 'daos/budgets_dao.dart';
import 'daos/categories_dao.dart';
import 'daos/exchange_rates_dao.dart';
import 'daos/planned_transactions_dao.dart';
import 'daos/reports_dao.dart';
import 'daos/settings_dao.dart';
import 'daos/transactions_dao.dart';
import 'tables/accounts.dart';
import 'tables/app_settings.dart';
import 'tables/budget_lines.dart';
import 'tables/budget_periods.dart';
import 'tables/categories.dart';
import 'tables/envelope_adjustments.dart';
import 'tables/exchange_rates.dart';
import 'tables/planned_transactions.dart';
import 'tables/transactions.dart';

part 'app_database.g.dart';

@DriftDatabase(
  tables: [
    Accounts,
    Categories,
    Transactions,
    BudgetPeriods,
    BudgetLines,
    EnvelopeAdjustments,
    AppSettings,
    ExchangeRates,
    PlannedTransactions,
  ],
  daos: [
    AccountsDao,
    CategoriesDao,
    TransactionsDao,
    BudgetsDao,
    PlannedTransactionsDao,
    ReportsDao,
    SettingsDao,
    ExchangeRatesDao,
  ],
)
class AppDatabase extends _$AppDatabase {
  AppDatabase() : super(_openConnection());

  AppDatabase.forTesting(super.e);

  @override
  int get schemaVersion => 6;

  @override
  MigrationStrategy get migration => MigrationStrategy(
        onCreate: (m) async {
          await m.createAll();
          await categoriesDao.seedDefaultsIfEmpty();
        },
        onUpgrade: (m, from, to) async {
          if (from < 2) {
            await m.addColumn(categories, categories.parentId);
          }
          if (from < 3) {
            await m.createTable(exchangeRates);
            await m.addColumn(transactions, transactions.toAmountCents);
          }
          if (from < 4) {
            await m.createTable(plannedTransactions);
          }
          if (from < 5) {
            await _migrateTransactionDatesToUtc();
          }
          if (from < 6) {
            await m.addColumn(
              plannedTransactions,
              plannedTransactions.weekdaysMask,
            );
            await _migrateWeeklyWeekdaysMask();
          }
        },
      );

  /// Existing weekly rows: single weekday from [PlannedTransactions.startDate].
  Future<void> _migrateWeeklyWeekdaysMask() async {
    final rows = await select(plannedTransactions).get();
    for (final row in rows) {
      if (row.occurrence != 'weekly' || row.weekdaysMask != 0) continue;
      final mask = 1 << (row.startDate.weekday - 1);
      await (update(plannedTransactions)..where((t) => t.id.equals(row.id)))
          .write(
        PlannedTransactionsCompanion(weekdaysMask: Value(mask)),
      );
    }
  }

  /// Legacy rows stored naive local dates; reinterpret as Beirut and persist UTC.
  Future<void> _migrateTransactionDatesToUtc() async {
    AppDateUtils.ensureInitialized();
    final rows = await select(transactions).get();
    for (final row in rows) {
      final utc = AppDateUtils.migrateNaiveToUtc(row.date);
      await (update(transactions)..where((t) => t.id.equals(row.id))).write(
        TransactionsCompanion(date: Value(utc)),
      );
    }
  }

  Future<void> seedOnFirstLaunch() => categoriesDao.seedDefaultsIfEmpty();
}

LazyDatabase _openConnection() {
  return LazyDatabase(() async {
    final dir = await getApplicationDocumentsDirectory();
    final file = File(p.join(dir.path, 'budgeter_101.sqlite'));
    return NativeDatabase.createInBackground(file);
  });
}
