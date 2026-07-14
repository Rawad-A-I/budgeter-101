class AppConstants {
  static const pageSize = 50;
  static const transactionPageSize = 50;
  static const recentTransactionLimit = 10;
  static const pinTimeoutMinutes = 5;
  static const overspendWarningPercent = 0.8;
  static const incomeVsExpenseMonths = 6;
  static const rollingAverageMonths = 3;
  static const pinSaltStorageKey = 'pin_salt';
}

enum AccountType {
  cash,
  bank,
  credit,
  savings;

  String get value => name;

  String get label => switch (this) {
        AccountType.cash => 'Cash',
        AccountType.bank => 'Bank',
        AccountType.credit => 'Credit Card',
        AccountType.savings => 'Savings',
      };

  bool get isLiability => this == AccountType.credit;

  static AccountType fromString(String s) => AccountType.values.byName(s);
}

enum CategoryType {
  income,
  expense;

  String get value => name;

  static CategoryType fromString(String s) => CategoryType.values.byName(s);
}

enum TransactionType {
  income,
  expense,
  transfer;

  String get value => name;

  String get label => switch (this) {
        TransactionType.income => 'Income',
        TransactionType.expense => 'Expense',
        TransactionType.transfer => 'Transfer',
      };

  static TransactionType fromString(String s) =>
      TransactionType.values.byName(s);
}

enum ThemeModeSetting { system, light, dark }
