import 'package:flutter/widgets.dart';

/// ISO 4217 currency metadata used for formatting and conversion.
class CurrencyInfo {
  const CurrencyInfo({
    required this.code,
    required this.name,
    required this.symbol,
    required this.decimalDigits,
  });

  final String code;
  final String name;
  final String symbol;
  final int decimalDigits;

  int get minorUnitFactor {
    var factor = 1;
    for (var i = 0; i < decimalDigits; i++) {
      factor *= 10;
    }
    return factor;
  }
}

class Currencies {
  Currencies._();

  static const defaultCode = 'USD';

  static const supported = <CurrencyInfo>[
    CurrencyInfo(code: 'USD', name: 'US Dollar', symbol: r'$', decimalDigits: 2),
    CurrencyInfo(code: 'EUR', name: 'Euro', symbol: '€', decimalDigits: 2),
    CurrencyInfo(code: 'GBP', name: 'British Pound', symbol: '£', decimalDigits: 2),
    CurrencyInfo(code: 'LBP', name: 'Lebanese Pound', symbol: 'LBP ', decimalDigits: 2),
    CurrencyInfo(code: 'CAD', name: 'Canadian Dollar', symbol: r'C$', decimalDigits: 2),
    CurrencyInfo(code: 'AUD', name: 'Australian Dollar', symbol: r'A$', decimalDigits: 2),
    CurrencyInfo(code: 'CHF', name: 'Swiss Franc', symbol: 'CHF ', decimalDigits: 2),
    CurrencyInfo(code: 'JPY', name: 'Japanese Yen', symbol: '¥', decimalDigits: 0),
  ];

  static CurrencyInfo find(String code) {
    return supported.firstWhere(
      (c) => c.code == code.toUpperCase(),
      orElse: () => supported.first,
    );
  }

  static String guessFromLocale() {
    final locale = WidgetsBinding.instance.platformDispatcher.locale;
    final country = locale.countryCode?.toUpperCase();
    if (country == null) return defaultCode;
    return switch (country) {
      'US' => 'USD',
      'GB' => 'GBP',
      'CA' => 'CAD',
      'AU' => 'AUD',
      'CH' => 'CHF',
      'JP' => 'JPY',
      'LB' => 'LBP',
      'DE' || 'FR' || 'IT' || 'ES' || 'NL' || 'BE' || 'AT' || 'IE' => 'EUR',
      _ => defaultCode,
    };
  }
}
