import 'package:budgeter_101/core/money.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('transaction amount validation via money parser', () {
    expect(Money.parseToCents('0'), 0);
    expect(Money.parseToCents('10.50'), 1050);
    expect(Money.parseToCents(''), isNull);
  });
}
