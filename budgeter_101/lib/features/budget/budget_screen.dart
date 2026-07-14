import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/date_utils.dart';
import '../../data/repositories/planned_transaction_repository.dart';
import '../../domain/planned/planned_occurrence.dart';
import '../../providers/providers.dart';
import 'budget_kanban_board.dart';

class BudgetScreen extends ConsumerStatefulWidget {
  const BudgetScreen({super.key});

  @override
  ConsumerState<BudgetScreen> createState() => _BudgetScreenState();
}

class _BudgetScreenState extends ConsumerState<BudgetScreen> {
  late DateTime _viewMonth;

  @override
  void initState() {
    super.initState();
    final now = DateTime.now();
    _viewMonth = DateTime(now.year, now.month);
  }

  void _shiftMonth(int delta) {
    setState(() {
      _viewMonth = DateTime(_viewMonth.year, _viewMonth.month + delta);
    });
  }

  Future<void> _moveStage(
    PlannedTransactionBoardItem item,
    PlannedStage stage,
  ) async {
    await ref.read(plannedTransactionRepositoryProvider).updateStage(
          item.row.item.id,
          stage,
          periodKey: item.periodKey,
        );
  }

  Future<void> _markDoneWithTransaction(PlannedTransactionBoardItem item) async {
    try {
      await ref.read(plannedTransactionRepositoryProvider).markDoneAndCreateTransaction(
            boardItem: item,
            transactionRepo: ref.read(transactionRepositoryProvider),
          );
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Transaction recorded')),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Could not record transaction: $e')),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final boardStream = ref
        .watch(plannedTransactionRepositoryProvider)
        .watchBoardForMonth(_viewMonth.year, _viewMonth.month);

    return Scaffold(
      appBar: AppBar(
        title: Text('Plan · ${AppDateUtils.monthLabel(_viewMonth)}'),
        actions: [
          IconButton(
            icon: const Icon(Icons.chevron_left),
            onPressed: () => _shiftMonth(-1),
          ),
          IconButton(
            icon: const Icon(Icons.chevron_right),
            onPressed: () => _shiftMonth(1),
          ),
        ],
      ),
      body: StreamBuilder<List<PlannedTransactionBoardItem>>(
        stream: boardStream,
        builder: (context, snapshot) {
          if (!snapshot.hasData) {
            return const Center(child: CircularProgressIndicator());
          }
          final items = snapshot.data!;
          if (items.isEmpty) {
            return Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      Icons.view_kanban_outlined,
                      size: 48,
                      color: Theme.of(context).colorScheme.outline,
                    ),
                    const SizedBox(height: 12),
                    const Text(
                      'No planned transactions this month',
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: 8),
                    Text(
                      'Add income or expenses you expect — weekly, monthly, or one-time.',
                      textAlign: TextAlign.center,
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                  ],
                ),
              ),
            );
          }

          return BudgetKanbanBoard(
            items: items,
            onMoveStage: _moveStage,
            onCardTap: (item) =>
                context.push('/budget/planned/${item.row.item.id}'),
            onMarkDoneWithTransaction: _markDoneWithTransaction,
          );
        },
      ),
      floatingActionButton: FloatingActionButton.extended(
        heroTag: 'budget-fab',
        onPressed: () => context.push('/budget/planned/new'),
        icon: const Icon(Icons.add),
        label: const Text('Plan'),
      ),
    );
  }
}
