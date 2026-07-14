import 'package:flutter/material.dart';

import '../../core/money.dart';
import '../../core/constants.dart';
import '../../data/database/app_database.dart';
import '../../l10n/app_strings.dart';

class MoneyText extends StatelessWidget {
  const MoneyText({
    super.key,
    required this.cents,
    this.style,
    this.color,
  });

  final int cents;
  final TextStyle? style;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    return Text(
      Money.formatCents(cents),
      style: style?.copyWith(color: color) ?? TextStyle(color: color),
    );
  }
}

class TransactionTile extends StatelessWidget {
  const TransactionTile({
    super.key,
    required this.transaction,
    this.accountName,
    this.categoryName,
    this.fromAccountName,
    this.toAccountName,
    this.onTap,
  });

  final Transaction transaction;
  final String? accountName;
  final String? categoryName;
  final String? fromAccountName;
  final String? toAccountName;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final type = TransactionType.fromString(transaction.type);
    final theme = Theme.of(context);

    late final Color amountColor;
    late final String title;
    late final String subtitle;

    switch (type) {
      case TransactionType.income:
        amountColor = Colors.green.shade700;
        title = categoryName ?? S.income;
        subtitle = accountName ?? '';
      case TransactionType.expense:
        amountColor = theme.colorScheme.error;
        title = categoryName ?? S.expense;
        subtitle = accountName ?? '';
      case TransactionType.transfer:
        amountColor = theme.colorScheme.primary;
        title = S.transfer;
        subtitle = '${fromAccountName ?? '?'} → ${toAccountName ?? '?'}';
    }

    final prefix = type == TransactionType.expense
        ? '-'
        : (type == TransactionType.income ? '+' : '');

    return ListTile(
      onTap: onTap,
      title: Text(title),
      subtitle: Text(
        subtitle.isNotEmpty ? subtitle : transaction.note,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
      ),
      trailing: Text(
        '$prefix${Money.formatCents(transaction.amountCents)}',
        style: TextStyle(
          fontWeight: FontWeight.w600,
          color: amountColor,
        ),
      ),
    );
  }
}
