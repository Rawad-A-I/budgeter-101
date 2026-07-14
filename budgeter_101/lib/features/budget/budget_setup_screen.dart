import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/constants.dart';
import '../../core/money.dart';
import '../../data/repositories/budget_repository.dart';
import '../../providers/providers.dart';

class _DraftLine {
  _DraftLine({
    required this.categoryId,
    required this.name,
    required this.suggested,
    this.limitCents = 0,
    this.allocationCents = 0,
    this.envelopeMode = false,
  });

  final int categoryId;
  final String name;
  final int suggested;
  int limitCents;
  int allocationCents;
  bool envelopeMode;
}

class BudgetSetupScreen extends ConsumerStatefulWidget {
  const BudgetSetupScreen({super.key});

  @override
  ConsumerState<BudgetSetupScreen> createState() => _BudgetSetupScreenState();
}

class _BudgetSetupScreenState extends ConsumerState<BudgetSetupScreen> {
  final _lines = <_DraftLine>[];
  int _incomeCents = 0;
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final now = DateTime.now();
    final budgetRepo = ref.read(budgetRepositoryProvider);
    final reportRepo = ref.read(reportRepositoryProvider);
    final converter = await ref.read(currencyConverterProvider.future);
    final categories = await ref
        .read(categoryRepositoryProvider)
        .getActiveHierarchy(CategoryType.expense);

    _incomeCents =
        await budgetRepo.getIncomeForMonth(now.year, now.month, converter: converter);

    final drafts = <_DraftLine>[];
    for (final row in categories) {
      final c = row.category;
      final avg = await reportRepo.categoryRollingAverage(
        c.id,
        converter: converter,
      );
      drafts.add(_DraftLine(
        categoryId: c.id,
        name: row.indentedName.trimLeft(),
        suggested: avg,
        limitCents: avg,
      ));
    }

    setState(() {
      _lines.addAll(drafts);
      _loading = false;
    });
  }

  int get _allocated =>
      _lines.fold(0, (sum, l) => sum + (l.envelopeMode ? l.allocationCents : 0));

  int get _available => _incomeCents - _allocated;

  Future<void> _save() async {
    final now = DateTime.now();
    await ref.read(budgetRepositoryProvider).createMonthlyPlan(
          year: now.year,
          month: now.month,
          lines: _lines
              .map(
                (l) => BudgetLineDraft(
                  categoryId: l.categoryId,
                  monthlyLimitCents: l.limitCents,
                  isEnvelopeMode: l.envelopeMode,
                  envelopeAllocatedCents: l.allocationCents,
                ),
              )
              .toList(),
        );
    if (mounted) context.pop();
  }

  @override
  Widget build(BuildContext context) {
    if (_loading) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }

    return Scaffold(
      appBar: AppBar(
        title: const Text('Set up this month'),
        actions: [TextButton(onPressed: _save, child: const Text('Save'))],
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(16),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text('Income: ${Money.format(_incomeCents)}'),
                Text(
                  'Available: ${Money.format(_available)}',
                  style: TextStyle(
                    color: _available < 0 ? Colors.red : Colors.green,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
          ),
          Expanded(
            child: ListView.builder(
              itemCount: _lines.length,
              itemBuilder: (_, i) {
                final line = _lines[i];
                return Card(
                  margin:
                      const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
                  child: Padding(
                    padding: const EdgeInsets.all(12),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(line.name,
                            style: Theme.of(context).textTheme.titleSmall),
                        Text('Suggested: ${Money.format(line.suggested)}',
                            style: Theme.of(context).textTheme.bodySmall),
                        const SizedBox(height: 8),
                        TextFormField(
                          initialValue: (line.limitCents / 100).toStringAsFixed(2),
                          decoration: const InputDecoration(
                            labelText: 'Monthly limit',
                            prefixText: r'$ ',
                            isDense: true,
                          ),
                          keyboardType: const TextInputType.numberWithOptions(
                              decimal: true),
                          onChanged: (v) {
                            line.limitCents = Money.parseToCents(v) ?? 0;
                            setState(() {});
                          },
                        ),
                        SwitchListTile(
                          contentPadding: EdgeInsets.zero,
                          title: const Text('Envelope mode'),
                          value: line.envelopeMode,
                          onChanged: (v) {
                            setState(() {
                              line.envelopeMode = v;
                              if (v && line.allocationCents == 0) {
                                line.allocationCents = line.limitCents;
                              }
                            });
                          },
                        ),
                        if (line.envelopeMode)
                          TextFormField(
                            initialValue:
                                (line.allocationCents / 100).toStringAsFixed(2),
                            decoration: const InputDecoration(
                              labelText: 'Allocate to envelope',
                              prefixText: r'$ ',
                              isDense: true,
                            ),
                            keyboardType: const TextInputType.numberWithOptions(
                                decimal: true),
                            onChanged: (v) {
                              line.allocationCents = Money.parseToCents(v) ?? 0;
                              setState(() {});
                            },
                          ),
                      ],
                    ),
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}
