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

  test('cross-currency transfer uses to_amount_cents for credit side', () async {
    final usdId = await db.accountsDao.insertAccount(
      AccountsCompanion.insert(
        name: 'USD',
        type: 'cash',
        currencyCode: const Value('USD'),
        openingBalanceCents: const Value(10000),
      ),
    );
    final lbpId = await db.accountsDao.insertAccount(
      AccountsCompanion.insert(
        name: 'LBP',
        type: 'bank',
        currencyCode: const Value('LBP'),
        openingBalanceCents: const Value(0),
      ),
    );

    final now = DateTime.now();
    await db.transactionsDao.insertTransaction(
      TransactionsCompanion.insert(
        type: 'transfer',
        amountCents: 200,
        toAmountCents: const Value(178000),
        date: now,
        fromAccountId: Value(usdId),
        toAccountId: Value(lbpId),
        createdAt: Value(now),
        updatedAt: Value(now),
      ),
    );

    expect(await db.accountsDao.getAccountBalanceCents(usdId), 9800);
    expect(await db.accountsDao.getAccountBalanceCents(lbpId), 178000);
  });
}
