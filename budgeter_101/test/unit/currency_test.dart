import 'package:budgeter_101/core/currency.dart';
import 'package:budgeter_101/core/currency_converter.dart';
import 'package:budgeter_101/core/money.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('Money', () {
    test('parseToCents handles dollar input', () {
      expect(Money.parseToCents('12.34'), 1234);
      expect(Money.parseToCents('\$1,234.56'), 123456);
    });

    test('formatCents displays currency', () {
      expect(Money.formatCents(1234), '\$12.34');
      expect(Money.formatCents(-500), '-\$5.00');
    });

    test('formats EUR amounts', () {
      expect(Money.formatCents(1050, currencyCode: 'EUR'), '€10.50');
    });

    test('formats JPY without decimals', () {
      expect(Money.formatCents(1500, currencyCode: 'JPY'), '¥1,500');
    });
  });

  group('CurrencyConverter', () {
    final converter = CurrencyConverter(
      baseCurrencyCode: 'USD',
      rates: [
        ExchangeRateQuote(
          fromCode: 'USD',
          toCode: 'LBP',
          rate: 89500,
          effectiveDate: DateTime(2025, 1, 1),
        ),
        ExchangeRateQuote(
          fromCode: 'EUR',
          toCode: 'USD',
          rate: 1.1,
          effectiveDate: DateTime(2025, 1, 1),
        ),
      ],
    );

    test('same currency returns unchanged', () {
      expect(
        converter.convert(amountCents: 1000, fromCode: 'USD', toCode: 'USD'),
        1000,
      );
    });

    test('converts USD to LBP', () {
      expect(
        converter.convert(amountCents: 100, fromCode: 'USD', toCode: 'LBP'),
        8950000,
      );
    });

    test('uses inverse rate', () {
      final lbpToUsd = converter.convert(
        amountCents: 8950000,
        fromCode: 'LBP',
        toCode: 'USD',
      );
      expect(lbpToUsd, closeTo(100, 1));
    });

    test('converts via base currency', () {
      expect(
        converter.convert(amountCents: 1000, fromCode: 'EUR', toCode: 'LBP'),
        closeTo(98454545, 100000),
      );
    });
  });
}
