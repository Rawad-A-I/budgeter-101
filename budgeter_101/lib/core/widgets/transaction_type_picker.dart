import 'package:flutter/material.dart';

import '../constants.dart';

/// Bottom sheet for choosing income, expense, or transfer before add form.
Future<TransactionType?> showTransactionTypePicker(BuildContext context) {
  return showModalBottomSheet<TransactionType>(
    context: context,
    showDragHandle: true,
    builder: (ctx) {
      return SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                'New transaction',
                style: Theme.of(ctx).textTheme.titleMedium,
              ),
              const SizedBox(height: 8),
              ...TransactionType.values.map((type) {
                final icon = switch (type) {
                  TransactionType.income => Icons.arrow_downward,
                  TransactionType.expense => Icons.arrow_upward,
                  TransactionType.transfer => Icons.swap_horiz,
                };
                return ListTile(
                  leading: Icon(icon),
                  title: Text(type.label),
                  onTap: () => Navigator.pop(ctx, type),
                );
              }),
            ],
          ),
        ),
      );
    },
  );
}
