import 'package:drift/drift.dart' hide isNull;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:budgeter_101/core/constants.dart';
import 'package:budgeter_101/data/database/app_database.dart';
import 'package:budgeter_101/data/repositories/planned_transaction_repository.dart';
import 'package:budgeter_101/domain/planned/planned_occurrence.dart';
import 'package:budgeter_101/domain/planned/planned_weekdays.dart';

void main() {
  late AppDatabase db;
  late PlannedTransactionRepository repo;

  setUp(() async {
    db = AppDatabase.forTesting(NativeDatabase.memory());
    await db.seedOnFirstLaunch();
    repo = PlannedTransactionRepository(db);
    await db.accountsDao.insertAccount(
      AccountsCompanion.insert(
        name: 'Cash',
        type: AccountType.cash.value,
      ),
    );
  });

  tearDown(() async {
    await db.close();
  });

  Future<int> defaultAccountId() async {
    return (await db.accountsDao.watchActiveAccounts().first).first.id;
  }

  Future<int> defaultExpenseCategoryId() async {
    return (await db.categoriesDao
            .watchActiveByType(CategoryType.expense.value)
            .first)
        .first
        .id;
  }

  test('create and watch board filters by month', () async {
    final accountId = await defaultAccountId();
    final categoryId = await defaultExpenseCategoryId();

    await repo.create(
      type: TransactionType.expense,
      amountCents: 5000,
      accountId: accountId,
      categoryId: categoryId,
      title: 'Rent',
      occurrence: PlannedOccurrence.monthly,
      startDate: DateTime(2026, 1, 1),
    );

    await repo.create(
      type: TransactionType.expense,
      amountCents: 1200,
      accountId: accountId,
      categoryId: categoryId,
      title: 'One-off',
      occurrence: PlannedOccurrence.once,
      startDate: DateTime(2026, 5, 20),
    );

    final jan = await repo.watchBoardForMonth(2026, 1).first;
    expect(jan, hasLength(1));
    expect(jan.first.row.item.title, 'Rent');

    final may = await repo.watchBoardForMonth(2026, 5).first;
    expect(may, hasLength(2));
  });

  test('stage transition persists completion period key', () async {
    final accountId = await defaultAccountId();
    final categoryId = await defaultExpenseCategoryId();

    final id = await repo.create(
      type: TransactionType.expense,
      amountCents: 1000,
      accountId: accountId,
      categoryId: categoryId,
      title: 'Bill',
      occurrence: PlannedOccurrence.monthly,
      startDate: DateTime(2026, 1, 1),
    );

    final board = await repo.watchBoardForMonth(2026, 7).first;
    final item = board.firstWhere((b) => b.row.item.id == id);

    await repo.updateStage(
      id,
      PlannedStage.done,
      periodKey: item.periodKey,
    );

    final updated = await repo.watchBoardForMonth(2026, 7).first;
    final doneItem = updated.firstWhere((b) => b.row.item.id == id);
    expect(doneItem.displayStage, PlannedStage.done);
    expect(doneItem.row.item.lastCompletedPeriodKey, item.periodKey);
  });

  test('weekly multi-day expands to multiple board items', () async {
    final accountId = await defaultAccountId();
    final categoryId = await defaultExpenseCategoryId();

    await repo.create(
      type: TransactionType.expense,
      amountCents: 500,
      accountId: accountId,
      categoryId: categoryId,
      title: 'Gym',
      occurrence: PlannedOccurrence.weekly,
      startDate: DateTime(2026, 7, 1),
      weekdaysMask: PlannedWeekdays.monday | PlannedWeekdays.friday,
    );

    final july = await repo.watchBoardForMonth(2026, 7).first;
    final gymItems = july.where((b) => b.row.item.title == 'Gym').toList();
    expect(gymItems.length, greaterThan(1));
    expect(
      gymItems.map((b) => b.occurrenceDate.weekday).toSet(),
      {DateTime.monday, DateTime.friday},
    );
  });
}
