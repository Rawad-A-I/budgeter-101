import '../../../core/constants.dart';

class BudgetLineStatus {
  BudgetLineStatus({
    required this.lineId,
    required this.categoryId,
    required this.categoryName,
    required this.categoryColor,
    required this.categoryIcon,
    required this.isEnvelopeMode,
    required this.monthlyLimitCents,
    required this.envelopeAllocatedCents,
    required this.spentCents,
    required this.effectiveLimitCents,
    required this.periodIncomeCents,
    required this.totalAllocatedCents,
  });

  final int lineId;
  final int categoryId;
  final String categoryName;
  final String categoryColor;
  final String categoryIcon;
  final bool isEnvelopeMode;
  final int monthlyLimitCents;
  final int envelopeAllocatedCents;
  final int spentCents;
  final int effectiveLimitCents;
  final int periodIncomeCents;
  final int totalAllocatedCents;

  int get remainingCents => effectiveLimitCents - spentCents;

  double get progress =>
      effectiveLimitCents <= 0 ? 0 : spentCents / effectiveLimitCents;

  BudgetProgressState get state {
    if (effectiveLimitCents <= 0) return BudgetProgressState.neutral;
    if (progress >= 1.0) return BudgetProgressState.over;
    if (progress >= AppConstants.overspendWarningPercent) {
      return BudgetProgressState.warning;
    }
    return BudgetProgressState.ok;
  }
}

enum BudgetProgressState { ok, warning, over, neutral }
