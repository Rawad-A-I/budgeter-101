import 'package:flutter/material.dart';

import '../../core/color_utils.dart';
import '../../core/date_utils.dart';
import '../../core/money.dart';
import '../../data/repositories/planned_transaction_repository.dart';
import '../../domain/planned/planned_occurrence.dart';
import '../../domain/planned/planned_weekdays.dart';

class PlannedTransactionCard extends StatelessWidget {
  const PlannedTransactionCard({
    super.key,
    required this.item,
    this.onTap,
    this.onLongPress,
  });

  final PlannedTransactionBoardItem item;
  final VoidCallback? onTap;
  final VoidCallback? onLongPress;

  @override
  Widget build(BuildContext context) {
    final row = item.row;
    final isExpense = row.item.type == 'expense';
    final theme = Theme.of(context);
    final occurrence = PlannedOccurrence.fromString(row.item.occurrence);
    final weekdaysLabel = occurrence == PlannedOccurrence.weekly
        ? PlannedWeekdays.formatShort(
            PlannedWeekdays.effectiveMask(
              row.item.weekdaysMask,
              row.item.startDate,
            ),
          )
        : null;

    return Card(
      margin: const EdgeInsets.only(bottom: 8),
      child: InkWell(
        onTap: onTap,
        onLongPress: onLongPress,
        borderRadius: BorderRadius.circular(12),
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      row.item.title.isNotEmpty
                          ? row.item.title
                          : (row.categoryName ?? row.accountName),
                      style: theme.textTheme.titleSmall,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  Chip(
                    label: Text(
                      weekdaysLabel != null
                          ? '${occurrence.label} · $weekdaysLabel'
                          : occurrence.label,
                      style: const TextStyle(fontSize: 10),
                    ),
                    visualDensity: VisualDensity.compact,
                    padding: EdgeInsets.zero,
                  ),
                ],
              ),
              const SizedBox(height: 6),
              Text(
                Money.formatSigned(
                  row.item.amountCents,
                  expense: isExpense,
                  currencyCode: row.accountCurrencyCode,
                ),
                style: theme.textTheme.titleMedium?.copyWith(
                  color: isExpense ? Colors.red.shade700 : Colors.green.shade700,
                  fontWeight: FontWeight.w600,
                ),
              ),
              if (row.categoryName != null) ...[
                const SizedBox(height: 4),
                Row(
                  children: [
                    if (row.categoryColor != null)
                      Container(
                        width: 8,
                        height: 8,
                        margin: const EdgeInsets.only(right: 6),
                        decoration: BoxDecoration(
                          color: colorFromHex(row.categoryColor!),
                          shape: BoxShape.circle,
                        ),
                      ),
                    Expanded(
                      child: Text(
                        row.categoryName!,
                        style: theme.textTheme.bodySmall,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ],
                ),
              ],
              const SizedBox(height: 4),
              Text(
                '${row.accountName} · ${AppDateUtils.shortDate(item.occurrenceDate)}',
                style: theme.textTheme.bodySmall?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
