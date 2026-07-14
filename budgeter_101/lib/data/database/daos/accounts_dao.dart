import 'package:drift/drift.dart';
import '../app_database.dart';
import '../tables/accounts.dart';

part 'accounts_dao.g.dart';

@DriftAccessor(tables: [Accounts])
class AccountsDao extends DatabaseAccessor<AppDatabase>
    with _$AccountsDaoMixin {
  AccountsDao(super.db);

  Stream<List<Account>> watchActiveAccounts() => (select(accounts)
        ..where((a) => a.isArchived.equals(false))
        ..orderBy([(a) => OrderingTerm.asc(a.name)]))
      .watch();

  Stream<List<Account>> watchAllAccounts() => (select(accounts)
        ..orderBy([(a) => OrderingTerm.asc(a.name)]))
      .watch();

  Future<Account?> getAccount(int id) =>
      (select(accounts)..where((a) => a.id.equals(id))).getSingleOrNull();

  Future<int> insertAccount(AccountsCompanion entry) =>
      into(accounts).insert(entry);

  Future<bool> updateAccount(AccountsCompanion entry) =>
      update(accounts).replace(entry);

  Future<int> archiveAccount(int id) => (update(accounts)
        ..where((a) => a.id.equals(id)))
      .write(const AccountsCompanion(isArchived: Value(true)));

  Future<int> deleteAccount(int id) =>
      (delete(accounts)..where((a) => a.id.equals(id))).go();

  Future<int> countTransactionsForAccount(int accountId) async {
    final incomeExpense = await customSelect(
      '''
      SELECT COUNT(*) AS c FROM transactions
      WHERE account_id = ? OR from_account_id = ? OR to_account_id = ?
      ''',
      variables: [
        Variable.withInt(accountId),
        Variable.withInt(accountId),
        Variable.withInt(accountId),
      ],
      readsFrom: {db.transactions},
    ).getSingle();
    return incomeExpense.read<int>('c');
  }

  /// Asset balance: opening + income - expense + transfers in - transfers out.
  /// Credit balance: opening - expense + income + transfers in - transfers out
  /// (credit expenses increase debt / more negative).
  Future<int> getAccountBalanceCents(int accountId) async {
    final account = await getAccount(accountId);
    if (account == null) return 0;
    final isCredit = account.type == 'credit';
    final opening = account.openingBalanceCents;

    final income = await _sumAmount(
      'account_id = ? AND type = ?',
      [accountId, 'income'],
    );
    final expense = await _sumAmount(
      'account_id = ? AND type = ?',
      [accountId, 'expense'],
    );
    final transferIn = await _sumAmount(
      'to_account_id = ? AND type = ?',
      [accountId, 'transfer'],
      amountColumn: 'COALESCE(to_amount_cents, amount_cents)',
    );
    final transferOut = await _sumAmount(
      'from_account_id = ? AND type = ?',
      [accountId, 'transfer'],
    );

    if (isCredit) {
      return opening - expense + income + transferIn - transferOut;
    }
    return opening + income - expense + transferIn - transferOut;
  }

  Stream<int> watchAccountBalanceCents(int accountId) {
    final query = customSelect(
      '''
      SELECT
        (SELECT opening_balance_cents FROM accounts WHERE id = ?) AS opening,
        (SELECT type FROM accounts WHERE id = ?) AS account_type,
        COALESCE((SELECT SUM(amount_cents) FROM transactions
          WHERE account_id = ? AND type = 'income'), 0) AS income_sum,
        COALESCE((SELECT SUM(amount_cents) FROM transactions
          WHERE account_id = ? AND type = 'expense'), 0) AS expense_sum,
        COALESCE((SELECT SUM(COALESCE(to_amount_cents, amount_cents)) FROM transactions
          WHERE to_account_id = ? AND type = 'transfer'), 0) AS transfer_in,
        COALESCE((SELECT SUM(amount_cents) FROM transactions
          WHERE from_account_id = ? AND type = 'transfer'), 0) AS transfer_out
      ''',
      variables: [
        Variable.withInt(accountId),
        Variable.withInt(accountId),
        Variable.withInt(accountId),
        Variable.withInt(accountId),
        Variable.withInt(accountId),
        Variable.withInt(accountId),
      ],
      readsFrom: {accounts, db.transactions},
    ).watchSingle();

    return query.map((row) {
      final opening = row.read<int>('opening');
      final isCredit = row.read<String>('account_type') == 'credit';
      final income = row.read<int>('income_sum');
      final expense = row.read<int>('expense_sum');
      final transferIn = row.read<int>('transfer_in');
      final transferOut = row.read<int>('transfer_out');
      if (isCredit) {
        return opening - expense + income + transferIn - transferOut;
      }
      return opening + income - expense + transferIn - transferOut;
    });
  }

  Future<int> getNetWorthCents() async {
    final all = await select(accounts).get();
    var total = 0;
    for (final a in all) {
      if (a.isArchived) continue;
      total += await getAccountBalanceCents(a.id);
    }
    return total;
  }

  Stream<int> watchNetWorthCents() {
    return select(accounts).watch().asyncMap((list) async {
      var total = 0;
      for (final a in list) {
        if (a.isArchived) continue;
        total += await getAccountBalanceCents(a.id);
      }
      return total;
    });
  }

  Future<int> _sumAmount(
    String where,
    List<Object> args, {
    String amountColumn = 'amount_cents',
  }) async {
    final result = await customSelect(
      'SELECT COALESCE(SUM($amountColumn), 0) AS s FROM transactions WHERE $where',
      variables: [
        for (final a in args)
          a is int ? Variable.withInt(a) : Variable.withString(a as String),
      ],
      readsFrom: {db.transactions},
    ).getSingle();
    return result.read<int>('s');
  }
}
