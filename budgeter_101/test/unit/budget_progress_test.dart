import 'package:budgeter_101/core/constants.dart';
import 'package:budgeter_101/domain/models/budget_line_status.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('budget progress warning at 80%', () {
    final status = BudgetLineStatus(
      lineId: 1,
      categoryId: 1,
      categoryName: 'Food',
      categoryColor: '#000',
      categoryIcon: 'food',
      isEnvelopeMode: false,
      monthlyLimitCents: 10000,
      envelopeAllocatedCents: 0,
      spentCents: 8500,
      effectiveLimitCents: 10000,
      periodIncomeCents: 50000,
      totalAllocatedCents: 0,
    );
    expect(status.state, BudgetProgressState.warning);
  });

  test('budget progress over at 100%', () {
    final status = BudgetLineStatus(
      lineId: 1,
      categoryId: 1,
      categoryName: 'Food',
      categoryColor: '#000',
      categoryIcon: 'food',
      isEnvelopeMode: true,
      monthlyLimitCents: 10000,
      envelopeAllocatedCents: 10000,
      spentCents: 12000,
      effectiveLimitCents: 10000,
      periodIncomeCents: 50000,
      totalAllocatedCents: 10000,
    );
    expect(status.state, BudgetProgressState.over);
  });
}
