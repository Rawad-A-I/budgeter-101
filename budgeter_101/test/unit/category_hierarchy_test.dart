import 'package:drift/drift.dart' hide isNull;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:budgeter_101/core/constants.dart';
import 'package:budgeter_101/data/database/app_database.dart';
import 'package:budgeter_101/data/repositories/category_repository.dart';

void main() {
  late AppDatabase db;
  late CategoryRepository categoryRepo;

  setUp(() async {
    db = AppDatabase.forTesting(NativeDatabase.memory());
    await db.seedOnFirstLaunch();
    categoryRepo = CategoryRepository(db);
  });

  tearDown(() async {
    await db.close();
  });

  test('create subcategory under parent', () async {
    final food = (await db.categoriesDao
            .getActiveByType(CategoryType.expense.value))
        .firstWhere((c) => c.name == 'Food');

    final subId = await categoryRepo.createCategory(
      name: 'Groceries',
      type: CategoryType.expense,
      parentId: food.id,
    );

    final sub = await categoryRepo.getById(subId);
    expect(sub?.parentId, food.id);
    expect(sub?.type, CategoryType.expense.value);
  });

  test('rejects subcategory with mismatched type', () async {
    final salary = (await db.categoriesDao
            .getActiveByType(CategoryType.income.value))
        .first;
    final food = (await db.categoriesDao
            .getActiveByType(CategoryType.expense.value))
        .first;

    expect(
      () => categoryRepo.createCategory(
        name: 'Bad',
        type: CategoryType.income,
        parentId: food.id,
      ),
      throwsA(isA<ArgumentError>()),
    );

    expect(
      () => categoryRepo.createCategory(
        name: 'Bad',
        type: CategoryType.expense,
        parentId: salary.id,
      ),
      throwsA(isA<ArgumentError>()),
    );
  });

  test('rejects nested subcategories', () async {
    final food = (await db.categoriesDao
            .getActiveByType(CategoryType.expense.value))
        .firstWhere((c) => c.name == 'Food');

    final groceriesId = await categoryRepo.createCategory(
      name: 'Groceries',
      type: CategoryType.expense,
      parentId: food.id,
    );

    expect(
      () => categoryRepo.createCategory(
        name: 'Organic',
        type: CategoryType.expense,
        parentId: groceriesId,
      ),
      throwsA(isA<ArgumentError>()),
    );
  });

  test('flattenCategoryHierarchy orders children under parent', () async {
    final food = (await db.categoriesDao
            .getActiveByType(CategoryType.expense.value))
        .firstWhere((c) => c.name == 'Food');

    await categoryRepo.createCategory(
      name: 'Groceries',
      type: CategoryType.expense,
      parentId: food.id,
    );
    await categoryRepo.createCategory(
      name: 'Dining Out',
      type: CategoryType.expense,
      parentId: food.id,
    );

    final rows = await categoryRepo.getActiveHierarchy(CategoryType.expense);
    final foodIndex = rows.indexWhere((r) => r.category.name == 'Food');
    final groceriesIndex = rows.indexWhere((r) => r.category.name == 'Groceries');
    final diningIndex = rows.indexWhere((r) => r.category.name == 'Dining Out');

    expect(rows[foodIndex].depth, 0);
    expect(rows[groceriesIndex].depth, 1);
    expect(rows[diningIndex].depth, 1);
    expect(groceriesIndex, greaterThan(foodIndex));
    expect(diningIndex, greaterThan(foodIndex));
  });

  test('deleteOrArchive cascades delete to subcategories without usage', () async {
    final food = (await db.categoriesDao
            .getActiveByType(CategoryType.expense.value))
        .firstWhere((c) => c.name == 'Food');

    final subId = await categoryRepo.createCategory(
      name: 'Groceries',
      type: CategoryType.expense,
      parentId: food.id,
    );

    final result = await categoryRepo.deleteOrArchive(food.id);
    expect(result, DeleteCategoryResult.deleted);
    expect(await categoryRepo.getById(food.id), isNull);
    expect(await categoryRepo.getById(subId), isNull);
  });

  test('deleteOrArchive archives subtree when subcategory has transactions',
      () async {
    final food = (await db.categoriesDao
            .getActiveByType(CategoryType.expense.value))
        .firstWhere((c) => c.name == 'Food');

    final subId = await categoryRepo.createCategory(
      name: 'Groceries',
      type: CategoryType.expense,
      parentId: food.id,
    );

    final accountId = await db.accountsDao.insertAccount(
      AccountsCompanion.insert(
        name: 'Cash',
        type: AccountType.cash.value,
      ),
    );

    await db.transactionsDao.insertTransaction(
      TransactionsCompanion.insert(
        type: TransactionType.expense.value,
        amountCents: 500,
        date: DateTime.now(),
        accountId: Value(accountId),
        categoryId: Value(subId),
      ),
    );

    final result = await categoryRepo.deleteOrArchive(food.id);
    expect(result, DeleteCategoryResult.archived);
    expect((await categoryRepo.getById(food.id))?.isArchived, isTrue);
    expect((await categoryRepo.getById(subId))?.isArchived, isTrue);
  });

  test('wouldCreateCycle prevents parent assignment loop', () async {
    final food = (await db.categoriesDao
            .getActiveByType(CategoryType.expense.value))
        .firstWhere((c) => c.name == 'Food');

    final subId = await categoryRepo.createCategory(
      name: 'Groceries',
      type: CategoryType.expense,
      parentId: food.id,
    );

    final sub = (await categoryRepo.getById(subId))!;
    expect(
      () => categoryRepo.updateCategory(sub, parentId: subId),
      throwsA(isA<ArgumentError>()),
    );
    expect(
      await db.categoriesDao.wouldCreateCycle(food.id, subId),
      isTrue,
    );
  });

  test('reports show subcategory spending separately with parent prefix', () async {
    final food = (await db.categoriesDao
            .getActiveByType(CategoryType.expense.value))
        .firstWhere((c) => c.name == 'Food');

    final subId = await categoryRepo.createCategory(
      name: 'Groceries',
      type: CategoryType.expense,
      parentId: food.id,
    );

    final accountId = await db.accountsDao.insertAccount(
      AccountsCompanion.insert(
        name: 'Cash',
        type: AccountType.cash.value,
      ),
    );

    final now = DateTime.now();
    await db.transactionsDao.insertTransaction(
      TransactionsCompanion.insert(
        type: TransactionType.expense.value,
        amountCents: 1200,
        date: now,
        accountId: Value(accountId),
        categoryId: Value(subId),
      ),
    );

    final spending = await db.reportsDao.spendingByCategory(now.year, now.month);
    final groceries = spending.firstWhere((s) => s.categoryId == subId);
    expect(groceries.categoryName, 'Food › Groceries');
    expect(groceries.totalCents, 1200);
  });
}
