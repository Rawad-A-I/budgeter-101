import 'package:budgeter_101/core/money.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('parseToCents handles dollar input', () {
    expect(Money.parseToCents('12.34'), 1234);
    expect(Money.parseToCents('\$1,234.56'), 123456);
  });

  test('formatCents displays currency', () {
    expect(Money.formatCents(1234), '\$12.34');
    expect(Money.formatCents(-500), '-\$5.00');
  });
}
