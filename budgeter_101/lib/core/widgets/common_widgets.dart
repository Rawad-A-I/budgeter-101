import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../domain/models/budget_line_status.dart';
import '../../l10n/app_strings.dart';

class BudgetProgressBar extends StatelessWidget {
  const BudgetProgressBar({
    super.key,
    required this.status,
  });

  final BudgetLineStatus status;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final progress = status.progress.clamp(0.0, 1.2);

    Color barColor;
    switch (status.state) {
      case BudgetProgressState.ok:
        barColor = theme.colorScheme.primary;
      case BudgetProgressState.warning:
        barColor = Colors.amber.shade700;
      case BudgetProgressState.over:
        barColor = theme.colorScheme.error;
      case BudgetProgressState.neutral:
        barColor = theme.colorScheme.outline;
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        ClipRRect(
          borderRadius: BorderRadius.circular(4),
          child: LinearProgressIndicator(
            value: progress > 1 ? 1 : progress,
            minHeight: 8,
            backgroundColor: theme.colorScheme.surfaceContainerHighest,
            color: barColor,
          ),
        ),
        if (status.state == BudgetProgressState.over)
          Padding(
            padding: const EdgeInsets.only(top: 4),
            child: Text(
              'Over budget',
              style: theme.textTheme.labelSmall?.copyWith(
                color: theme.colorScheme.error,
              ),
            ),
          ),
      ],
    );
  }
}

class CategoryChip extends StatelessWidget {
  const CategoryChip({
    super.key,
    required this.label,
    required this.selected,
    required this.onSelected,
    this.color,
  });

  final String label;
  final bool selected;
  final VoidCallback onSelected;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    return FilterChip(
      label: Text(label),
      selected: selected,
      onSelected: (_) => onSelected(),
      selectedColor: color?.withValues(alpha: 0.3),
      checkmarkColor: color,
    );
  }
}

void showSnack(BuildContext context, String message) {
  ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(message)));
}

Future<bool?> confirmDialog(
  BuildContext context, {
  required String title,
  required String message,
  String confirmLabel = S.delete,
}) {
  return showDialog<bool>(
    context: context,
    builder: (ctx) => AlertDialog(
      title: Text(title),
      content: Text(message),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(ctx, false),
          child: const Text(S.cancel),
        ),
        TextButton(
          onPressed: () => Navigator.pop(ctx, true),
          child: Text(confirmLabel),
        ),
      ],
    ),
  );
}

void popOrGo(BuildContext context) {
  if (context.canPop()) {
    context.pop();
  }
}
