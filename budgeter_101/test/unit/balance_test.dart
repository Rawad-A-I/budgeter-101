import 'package:drift/drift.dart';
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:budgeter_101/data/database/app_database.dart';

void main() {
  late AppDatabase db;

  setUp(() async {
    db = AppDatabase.forTesting(NativeDatabase.memory());
    await db.seedOnFirstLaunch();
  });

  tearDown(() async {
    await db.close();
  });

  test('asset account balance includes income expense and transfers', () async {
    final cashId = await db.accountsDao.insertAccount(
      AccountsCompanion.insert(
        name: 'Cash',
        type: 'cash',
      ),
    );
    final bankId = await db.accountsDao.insertAccount(
      AccountsCompanion.insert(
        name: 'Bank',
        type: 'bank',
        openingBalanceCents: const Value(10000),
      ),
    );

    final food = await db.categoriesDao.getById(1);

    final now = DateTime.now();
    await db.transactionsDao.insertTransaction(
      TransactionsCompanion.insert(
        type: 'income',
        amountCents: 50000,
        date: now,
        accountId: Value(cashId),
        categoryId: Value(food!.id),
        createdAt: Value(now),
        updatedAt: Value(now),
      ),
    );
    await db.transactionsDao.insertTransaction(
      TransactionsCompanion.insert(
        type: 'expense',
        amountCents: 1500,
        date: now,
        accountId: Value(cashId),
        categoryId: Value(food.id),
        createdAt: Value(now),
        updatedAt: Value(now),
      ),
    );
    await db.transactionsDao.insertTransaction(
      TransactionsCompanion.insert(
        type: 'transfer',
        amountCents: 2000,
        date: now,
        fromAccountId: Value(cashId),
        toAccountId: Value(bankId),
        createdAt: Value(now),
        updatedAt: Value(now),
      ),
    );

    expect(await db.accountsDao.getAccountBalanceCents(cashId), 46500);
    expect(await db.accountsDao.getAccountBalanceCents(bankId), 12000);
  });

  test('credit account expense increases debt', () async {
    final creditId = await db.accountsDao.insertAccount(
      AccountsCompanion.insert(
        name: 'Card',
        type: 'credit',
        openingBalanceCents: const Value(0),
      ),
    );
    final food = await db.categoriesDao.getById(1);

    final now = DateTime.now();
    await db.transactionsDao.insertTransaction(
      TransactionsCompanion.insert(
        type: 'expense',
        amountCents: 3000,
        date: now,
        accountId: Value(creditId),
        categoryId: Value(food!.id),
        createdAt: Value(now),
        updatedAt: Value(now),
      ),
    );

    expect(await db.accountsDao.getAccountBalanceCents(creditId), -3000);
  });
}
