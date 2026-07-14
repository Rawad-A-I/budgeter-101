import 'package:drift/drift.dart' hide isNull;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:budgeter_101/core/constants.dart';
import 'package:budgeter_101/core/money.dart';
import 'package:budgeter_101/data/database/app_database.dart';
import 'package:budgeter_101/data/repositories/settings_repository.dart';

void main() {
  late AppDatabase db;

  setUp(() async {
    db = AppDatabase.forTesting(NativeDatabase.memory());
    await db.seedOnFirstLaunch();
  });

  tearDown(() async {
    await db.close();
  });

  test('Money.parseToCents parses decimal amounts', () {
    expect(Money.parseToCents('12.50'), 1250);
    expect(Money.parseToCents('0'), 0);
    expect(Money.parseToCents('abc'), isNull);
  });

  test('transfer updates both account balances', () async {
    final cashId = await db.accountsDao.insertAccount(
      AccountsCompanion.insert(
        name: 'Cash',
        type: AccountType.cash.value,
        openingBalanceCents: const Value(10000),
      ),
    );
    final bankId = await db.accountsDao.insertAccount(
      AccountsCompanion.insert(
        name: 'Bank',
        type: AccountType.bank.value,
        openingBalanceCents: const Value(50000),
      ),
    );

    await db.transactionsDao.insertTransaction(
      TransactionsCompanion.insert(
        type: TransactionType.transfer.value,
        amountCents: 2000,
        date: DateTime.now(),
        fromAccountId: Value(bankId),
        toAccountId: Value(cashId),
      ),
    );

    expect(await db.accountsDao.getAccountBalanceCents(bankId), 48000);
    expect(await db.accountsDao.getAccountBalanceCents(cashId), 12000);
  });

  test('credit card expense increases debt', () async {
    final cardId = await db.accountsDao.insertAccount(
      AccountsCompanion.insert(
        name: 'Card',
        type: AccountType.credit.value,
      ),
    );
    final food = (await db.categoriesDao
            .watchActiveByType(CategoryType.expense.value)
            .first)
        .first;

    await db.transactionsDao.insertTransaction(
      TransactionsCompanion.insert(
        type: TransactionType.expense.value,
        amountCents: 3500,
        date: DateTime.now(),
        accountId: Value(cardId),
        categoryId: Value(food.id),
      ),
    );

    expect(await db.accountsDao.getAccountBalanceCents(cardId), -3500);
  });

  test('watchRecent filters by account including transfers', () async {
    final cashId = await db.accountsDao.insertAccount(
      AccountsCompanion.insert(
        name: 'Cash',
        type: AccountType.cash.value,
        openingBalanceCents: const Value(10000),
      ),
    );
    final bankId = await db.accountsDao.insertAccount(
      AccountsCompanion.insert(
        name: 'Bank',
        type: AccountType.bank.value,
        openingBalanceCents: const Value(50000),
      ),
    );
    final food = (await db.categoriesDao
            .watchActiveByType(CategoryType.expense.value)
            .first)
        .first;

    await db.transactionsDao.insertTransaction(
      TransactionsCompanion.insert(
        type: TransactionType.expense.value,
        amountCents: 500,
        date: DateTime(2026, 1, 1),
        accountId: Value(cashId),
        categoryId: Value(food.id),
      ),
    );
    await db.transactionsDao.insertTransaction(
      TransactionsCompanion.insert(
        type: TransactionType.transfer.value,
        amountCents: 1000,
        date: DateTime(2026, 1, 2),
        fromAccountId: Value(bankId),
        toAccountId: Value(cashId),
      ),
    );
    await db.transactionsDao.insertTransaction(
      TransactionsCompanion.insert(
        type: TransactionType.expense.value,
        amountCents: 200,
        date: DateTime(2026, 1, 3),
        accountId: Value(bankId),
        categoryId: Value(food.id),
      ),
    );

    final cashRecent =
        await db.transactionsDao.watchRecent(accountId: cashId).first;
    expect(cashRecent, hasLength(2));
    expect(cashRecent.every((t) =>
        t.accountId == cashId ||
        t.fromAccountId == cashId ||
        t.toAccountId == cashId), isTrue);

    final allRecent = await db.transactionsDao.watchRecent().first;
    expect(allRecent, hasLength(3));
  });

  test('default account id persists via settings repository', () async {
    final repo = SettingsRepository(db);
    await repo.setDefaultAccountId(42);
    expect(await repo.getDefaultAccountId(), 42);
    await repo.setDefaultAccountId(null);
    expect(await repo.getDefaultAccountId(), isNull);
  });
}
