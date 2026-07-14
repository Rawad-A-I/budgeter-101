import 'package:flutter_test/flutter_test.dart';

import 'package:budgeter_101/core/constants.dart';
import 'package:budgeter_101/data/repositories/transaction_repository.dart';
import 'package:drift/native.dart';
import 'package:budgeter_101/data/database/app_database.dart';

void main() {
  late AppDatabase db;
  late TransactionRepository repo;

  setUp(() async {
    db = AppDatabase.forTesting(NativeDatabase.memory());
    await db.seedOnFirstLaunch();
    repo = TransactionRepository(db);
  });

  tearDown(() async {
    await db.close();
  });

  test('rejects transfer with same accounts', () {
    expect(
      () => repo.createTransaction(
        type: TransactionType.transfer,
        amountCents: 100,
        date: DateTime.now(),
        fromAccountId: 1,
        toAccountId: 1,
      ),
      throwsArgumentError,
    );
  });

  test('rejects income without category', () {
    expect(
      () => repo.createTransaction(
        type: TransactionType.income,
        amountCents: 100,
        date: DateTime.now(),
        accountId: 1,
      ),
      throwsArgumentError,
    );
  });

  test('rejects zero amount', () {
    expect(
      () => repo.createTransaction(
        type: TransactionType.expense,
        amountCents: 0,
        date: DateTime.now(),
        accountId: 1,
        categoryId: 1,
      ),
      throwsArgumentError,
    );
  });
}
