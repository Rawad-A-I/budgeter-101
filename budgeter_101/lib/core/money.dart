import 'package:intl/intl.dart';

import 'currency.dart';

class Money {
  static String format(int cents, {String currencyCode = Currencies.defaultCode}) {
    final info = Currencies.find(currencyCode);
    final formatter = NumberFormat.currency(
      symbol: info.symbol,
      decimalDigits: info.decimalDigits,
    );
    return formatter.format(cents / info.minorUnitFactor);
  }

  static String formatCents(int cents, {String currencyCode = Currencies.defaultCode}) =>
      format(cents, currencyCode: currencyCode);

  static String centsToInputString(int cents, {String currencyCode = Currencies.defaultCode}) {
    final info = Currencies.find(currencyCode);
    return (cents / info.minorUnitFactor).toStringAsFixed(info.decimalDigits);
  }

  static int? parseToCents(String input, {String currencyCode = Currencies.defaultCode}) {
    final cleaned = input.replaceAll(RegExp(r'[^\d.]'), '');
    if (cleaned.isEmpty) return null;
    final value = double.tryParse(cleaned);
    if (value == null || value < 0) return null;
    final info = Currencies.find(currencyCode);
    return (value * info.minorUnitFactor).round();
  }

  static String formatSigned(
    int cents, {
    bool expense = false,
    String currencyCode = Currencies.defaultCode,
  }) {
    final prefix = expense ? '-' : '';
    return '$prefix${format(cents, currencyCode: currencyCode)}';
  }

  static String symbolFor(String currencyCode) => Currencies.find(currencyCode).symbol;
}
