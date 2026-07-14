import 'package:drift/drift.dart';

import '../database/app_database.dart';
import '../../core/constants.dart';
import '../../core/currency_converter.dart';

class AccountRepository {
  AccountRepository(this._db);

  final AppDatabase _db;

  Stream<List<Account>> watchActiveAccounts() =>
      _db.accountsDao.watchActiveAccounts();

  Stream<List<Account>> watchAllAccounts() =>
      _db.accountsDao.watchAllAccounts();

  Future<Account?> getAccount(int id) => _db.accountsDao.getAccount(id);

  Future<int> createAccount({
    required String name,
    required AccountType type,
    required int openingBalanceCents,
    String currencyCode = 'USD',
    String color = '#4CAF50',
    String icon = 'wallet',
  }) {
    return _db.accountsDao.insertAccount(
      AccountsCompanion.insert(
        name: name,
        type: type.value,
        openingBalanceCents: Value(openingBalanceCents),
        currencyCode: Value(currencyCode.toUpperCase()),
        color: Value(color),
        icon: Value(icon),
      ),
    );
  }

  Future<bool> updateAccount(Account account) {
    return _db.accountsDao.updateAccount(
      AccountsCompanion(
        id: Value(account.id),
        name: Value(account.name),
        type: Value(account.type),
        openingBalanceCents: Value(account.openingBalanceCents),
        currencyCode: Value(account.currencyCode),
        color: Value(account.color),
        icon: Value(account.icon),
        isArchived: Value(account.isArchived),
        createdAt: Value(account.createdAt),
      ),
    );
  }

  Future<DeleteAccountResult> deleteOrArchive(int id) async {
    final count = await _db.accountsDao.countTransactionsForAccount(id);
    if (count > 0) {
      await _db.accountsDao.archiveAccount(id);
      return DeleteAccountResult.archived;
    }
    await _db.accountsDao.deleteAccount(id);
    return DeleteAccountResult.deleted;
  }

  Future<void> archiveAccount(int id) => _db.accountsDao.archiveAccount(id);

  Future<int> getBalanceCents(int accountId) =>
      _db.accountsDao.getAccountBalanceCents(accountId);

  Stream<int> watchBalanceCents(int accountId) =>
      _db.accountsDao.watchAccountBalanceCents(accountId);

  Stream<int> watchNetWorthCents() => _db.accountsDao.watchNetWorthCents();

  Future<int> getNetWorthInBaseCurrency(CurrencyConverter converter) async {
    final accounts = await _db.accountsDao.watchAllAccounts().first;
    var total = 0;
    for (final account in accounts) {
      if (account.isArchived) continue;
      final balance = await getBalanceCents(account.id);
      total += converter.convert(
        amountCents: balance,
        fromCode: account.currencyCode,
        toCode: converter.baseCurrencyCode,
      );
    }
    return total;
  }

  Stream<int> watchNetWorthInBaseCurrency(CurrencyConverter converter) {
    return _db.accountsDao.watchAllAccounts().asyncMap((accounts) async {
      var total = 0;
      for (final account in accounts) {
        if (account.isArchived) continue;
        final balance = await getBalanceCents(account.id);
        total += converter.convert(
          amountCents: balance,
          fromCode: account.currencyCode,
          toCode: converter.baseCurrencyCode,
        );
      }
      return total;
    });
  }
}

enum DeleteAccountResult { deleted, archived }
