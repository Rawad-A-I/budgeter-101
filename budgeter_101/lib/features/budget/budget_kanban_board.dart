import 'package:flutter/material.dart';

import '../../data/repositories/planned_transaction_repository.dart';
import '../../domain/planned/planned_occurrence.dart';
import 'planned_transaction_card.dart';

class BudgetKanbanBoard extends StatelessWidget {
  const BudgetKanbanBoard({
    super.key,
    required this.items,
    required this.onMoveStage,
    required this.onCardTap,
    this.onMarkDoneWithTransaction,
  });

  final List<PlannedTransactionBoardItem> items;
  final void Function(PlannedTransactionBoardItem item, PlannedStage stage)
      onMoveStage;
  final void Function(PlannedTransactionBoardItem item) onCardTap;
  final void Function(PlannedTransactionBoardItem item)?
      onMarkDoneWithTransaction;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final horizontal = constraints.maxWidth > 700;
        final columns = PlannedStage.values;

        if (horizontal) {
          return Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: columns
                .map(
                  (stage) => Expanded(
                    child: _KanbanColumn(
                      stage: stage,
                      items: items.where((i) => i.displayStage == stage).toList(),
                      onMoveStage: onMoveStage,
                      onCardTap: onCardTap,
                      onMarkDoneWithTransaction: onMarkDoneWithTransaction,
                    ),
                  ),
                )
                .toList(),
          );
        }

        return ListView(
          padding: const EdgeInsets.all(12),
          children: columns
              .map(
                (stage) => _KanbanColumn(
                  stage: stage,
                  items: items.where((i) => i.displayStage == stage).toList(),
                  onMoveStage: onMoveStage,
                  onCardTap: onCardTap,
                  onMarkDoneWithTransaction: onMarkDoneWithTransaction,
                  compact: true,
                ),
              )
              .toList(),
        );
      },
    );
  }
}

class _KanbanColumn extends StatelessWidget {
  const _KanbanColumn({
    required this.stage,
    required this.items,
    required this.onMoveStage,
    required this.onCardTap,
    this.onMarkDoneWithTransaction,
    this.compact = false,
  });

  final PlannedStage stage;
  final List<PlannedTransactionBoardItem> items;
  final void Function(PlannedTransactionBoardItem item, PlannedStage stage)
      onMoveStage;
  final void Function(PlannedTransactionBoardItem item) onCardTap;
  final void Function(PlannedTransactionBoardItem item)?
      onMarkDoneWithTransaction;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final headerColor = switch (stage) {
      PlannedStage.planned => theme.colorScheme.primaryContainer,
      PlannedStage.due => theme.colorScheme.tertiaryContainer,
      PlannedStage.done => theme.colorScheme.surfaceContainerHighest,
    };

    return Padding(
      padding: EdgeInsets.all(compact ? 0 : 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            decoration: BoxDecoration(
              color: headerColor,
              borderRadius: BorderRadius.circular(8),
            ),
            child: Row(
              children: [
                Text(
                  stage.label,
                  style: theme.textTheme.titleSmall?.copyWith(
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const Spacer(),
                Text('${items.length}'),
              ],
            ),
          ),
          const SizedBox(height: 8),
          DragTarget<PlannedTransactionBoardItem>(
            onWillAcceptWithDetails: (_) => true,
            onAcceptWithDetails: (details) =>
                onMoveStage(details.data, stage),
            builder: (context, candidate, rejected) {
              return AnimatedContainer(
                duration: const Duration(milliseconds: 150),
                constraints: BoxConstraints(
                  minHeight: compact ? 80 : 120,
                ),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(
                    color: candidate.isNotEmpty
                        ? theme.colorScheme.primary
                        : theme.dividerColor.withValues(alpha: 0.4),
                  ),
                ),
                padding: const EdgeInsets.all(8),
                child: items.isEmpty
                    ? Center(
                        child: Text(
                          'Drop here',
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: theme.colorScheme.onSurfaceVariant,
                          ),
                        ),
                      )
                    : ListView(
                        shrinkWrap: compact,
                        physics: compact
                            ? const NeverScrollableScrollPhysics()
                            : null,
                        children: items.map((item) {
                          return LongPressDraggable<PlannedTransactionBoardItem>(
                            data: item,
                            feedback: Material(
                              elevation: 4,
                              child: SizedBox(
                                width: 260,
                                child: PlannedTransactionCard(item: item),
                              ),
                            ),
                            childWhenDragging: Opacity(
                              opacity: 0.4,
                              child: PlannedTransactionCard(item: item),
                            ),
                            child: PlannedTransactionCard(
                              item: item,
                              onTap: () => _showCardActions(context, item),
                              onLongPress: () => _showCardActions(context, item),
                            ),
                          );
                        }).toList(),
                      ),
              );
            },
          ),
          if (compact) const SizedBox(height: 16),
        ],
      ),
    );
  }

  void _showCardActions(BuildContext context, PlannedTransactionBoardItem item) {
    showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      builder: (ctx) {
        return SafeArea(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              ListTile(
                leading: const Icon(Icons.edit_outlined),
                title: const Text('Edit'),
                onTap: () {
                  Navigator.pop(ctx);
                  onCardTap(item);
                },
              ),
              for (final stage in PlannedStage.values)
                if (stage != item.displayStage)
                  ListTile(
                    leading: Icon(_stageIcon(stage)),
                    title: Text('Move to ${stage.label}'),
                    onTap: () {
                      Navigator.pop(ctx);
                      onMoveStage(item, stage);
                    },
                  ),
              if (onMarkDoneWithTransaction != null &&
                  item.displayStage != PlannedStage.done)
                ListTile(
                  leading: const Icon(Icons.check_circle_outline),
                  title: const Text('Mark done & add transaction'),
                  onTap: () {
                    Navigator.pop(ctx);
                    onMarkDoneWithTransaction!(item);
                  },
                ),
            ],
          ),
        );
      },
    );
  }

  IconData _stageIcon(PlannedStage stage) {
    return switch (stage) {
      PlannedStage.planned => Icons.schedule_outlined,
      PlannedStage.due => Icons.event_available_outlined,
      PlannedStage.done => Icons.check_circle_outline,
    };
  }
}
