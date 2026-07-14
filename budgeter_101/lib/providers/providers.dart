import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/currency.dart';
import '../core/currency_converter.dart';
import '../data/database/app_database.dart';
import '../data/repositories/account_repository.dart';
import '../data/repositories/budget_repository.dart';
import '../data/repositories/planned_transaction_repository.dart';
import '../data/repositories/category_repository.dart';
import '../data/repositories/exchange_rate_repository.dart';
import '../data/repositories/export_repository.dart';
import '../data/repositories/report_repository.dart';
import '../data/repositories/settings_repository.dart';
import '../data/repositories/transaction_repository.dart';
import '../core/constants.dart';
import '../core/security/pin_service.dart';
import '../data/database/daos/reports_dao.dart';
import '../domain/models/category_hierarchy.dart';

final pinServiceProvider = Provider<PinService>((ref) => PinService());

final databaseProvider = Provider<AppDatabase>((ref) {
  final db = AppDatabase();
  ref.onDispose(db.close);
  return db;
});

final accountRepositoryProvider = Provider(
  (ref) => AccountRepository(ref.watch(databaseProvider)),
);
final categoryRepositoryProvider = Provider(
  (ref) => CategoryRepository(ref.watch(databaseProvider)),
);
final transactionRepositoryProvider = Provider(
  (ref) => TransactionRepository(ref.watch(databaseProvider)),
);
final budgetRepositoryProvider = Provider(
  (ref) => BudgetRepository(ref.watch(databaseProvider)),
);
final plannedTransactionRepositoryProvider = Provider(
  (ref) => PlannedTransactionRepository(ref.watch(databaseProvider)),
);
final reportRepositoryProvider = Provider(
  (ref) => ReportRepository(ref.watch(databaseProvider)),
);
final settingsRepositoryProvider = Provider(
  (ref) => SettingsRepository(ref.watch(databaseProvider)),
);
final exportRepositoryProvider = Provider(
  (ref) => ExportRepository(ref.watch(databaseProvider)),
);
final exchangeRateRepositoryProvider = Provider(
  (ref) => ExchangeRateRepository(ref.watch(databaseProvider)),
);

final baseCurrencyProvider = StreamProvider<String>((ref) {
  return ref.watch(settingsRepositoryProvider).watchBaseCurrency();
});

final currencyConverterProvider = FutureProvider<CurrencyConverter>((ref) async {
  final base = await ref.watch(baseCurrencyProvider.future);
  return ref.watch(exchangeRateRepositoryProvider).buildConverter(base);
});

final activeAccountsProvider = StreamProvider<List<Account>>((ref) {
  return ref.watch(accountRepositoryProvider).watchActiveAccounts();
});

final allAccountsProvider = StreamProvider<List<Account>>((ref) {
  return ref.watch(accountRepositoryProvider).watchAllAccounts();
});

final expenseCategoriesProvider = StreamProvider<List<Category>>((ref) {
  return ref
      .watch(categoryRepositoryProvider)
      .watchActiveByType(CategoryType.expense);
});

final incomeCategoriesProvider = StreamProvider<List<Category>>((ref) {
  return ref
      .watch(categoryRepositoryProvider)
      .watchActiveByType(CategoryType.income);
});

final allCategoriesProvider = StreamProvider<List<Category>>((ref) {
  return ref.watch(categoryRepositoryProvider).watchAll();
});

final expenseCategoriesHierarchyProvider =
    FutureProvider<List<CategoryRow>>((ref) async {
  ref.watch(expenseCategoriesProvider);
  return ref.read(categoryRepositoryProvider).getActiveHierarchy(CategoryType.expense);
});

final incomeCategoriesHierarchyProvider =
    FutureProvider<List<CategoryRow>>((ref) async {
  ref.watch(incomeCategoriesProvider);
  return ref.read(categoryRepositoryProvider).getActiveHierarchy(CategoryType.income);
});

final allCategoriesHierarchyProvider = FutureProvider<List<CategoryRow>>((ref) async {
  ref.watch(allCategoriesProvider);
  return ref.read(categoryRepositoryProvider).getAllHierarchy();
});

final recentTransactionsProvider = StreamProvider<List<Transaction>>((ref) {
  return ref.watch(transactionRepositoryProvider).watchRecent(limit: 10);
});

final netWorthProvider = StreamProvider<int>((ref) async* {
  final converter = await ref.watch(currencyConverterProvider.future);
  yield* ref
      .watch(accountRepositoryProvider)
      .watchNetWorthInBaseCurrency(converter);
});

final accountBalanceProvider = StreamProvider.family<int, int>((ref, id) {
  return ref.watch(accountRepositoryProvider).watchBalanceCents(id);
});

final monthSummariesProvider = FutureProvider((ref) async {
  final converter = await ref.watch(currencyConverterProvider.future);
  return ref.watch(reportRepositoryProvider).incomeVsExpense(
        months: 6,
        converter: converter,
      );
});

final categorySpendingProvider =
    FutureProvider.family<List<CategorySpending>, DateTime>((ref, month) async {
  final converter = await ref.watch(currencyConverterProvider.future);
  return ref.watch(reportRepositoryProvider).spendingByCategory(
        month.year,
        month.month,
        converter: converter,
      );
});

final onboardingCompleteProvider = FutureProvider<bool>((ref) async {
  return ref.watch(settingsRepositoryProvider).isOnboardingComplete();
});

final defaultAccountIdProvider = FutureProvider<int?>((ref) async {
  return ref.watch(settingsRepositoryProvider).getDefaultAccountId();
});

final exchangeRatesProvider = StreamProvider((ref) {
  return ref.watch(exchangeRateRepositoryProvider).watchAll();
});

final accountByIdProvider = FutureProvider.family<Account?, int>((ref, id) {
  return ref.watch(accountRepositoryProvider).getAccount(id);
});

final selectedAccountIdProvider = StateProvider<int?>((ref) => null);

void selectDashboardAccount(WidgetRef ref, int? accountId) {
  ref.read(selectedAccountIdProvider.notifier).state = accountId;
}
