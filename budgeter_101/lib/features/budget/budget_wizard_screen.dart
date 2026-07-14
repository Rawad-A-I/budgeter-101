import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/constants.dart';
import '../../core/money.dart';
import '../../core/widgets/common_widgets.dart';
import '../../data/database/app_database.dart';
import '../../data/repositories/budget_repository.dart';
import '../../l10n/app_strings.dart';
import '../../providers/providers.dart';

class BudgetWizardScreen extends ConsumerStatefulWidget {
  const BudgetWizardScreen({super.key});

  @override
  ConsumerState<BudgetWizardScreen> createState() => _BudgetWizardScreenState();
}

class _BudgetWizardDraft {
  _BudgetWizardDraft({
    required this.category,
    required this.suggestedLimitCents,
  });

  final Category category;
  int suggestedLimitCents;
  int limitCents = 0;
  bool isEnvelopeMode = false;
  int envelopeAllocatedCents = 0;
}

class _BudgetWizardScreenState extends ConsumerState<BudgetWizardScreen> {
  final List<_BudgetWizardDraft> _drafts = [];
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
    final categories = await ref
        .read(categoryRepositoryProvider)
        .watchActiveByType(CategoryType.expense)
        .first;

    final converter = await ref.read(currencyConverterProvider.future);
    _incomeCents = await budgetRepo.getIncomeForMonth(
      now.year,
      now.month,
      converter: converter,
    );

    for (final cat in categories) {
      final avg = await reportRepo.categoryRollingAverage(
        cat.id,
        converter: converter,
      );
      _drafts.add(
        _BudgetWizardDraft(
          category: cat,
          suggestedLimitCents: avg,
        )..limitCents = avg,
      );
    }

    if (mounted) setState(() => _loading = false);
  }

  int get _totalAllocated =>
      _drafts.fold(0, (sum, d) => sum + (d.isEnvelopeMode ? d.envelopeAllocatedCents : 0));

  Future<void> _save() async {
    final now = DateTime.now();
    final lines = _drafts
        .map(
          (d) => BudgetLineDraft(
            categoryId: d.category.id,
            monthlyLimitCents: d.limitCents,
            isEnvelopeMode: d.isEnvelopeMode,
            envelopeAllocatedCents: d.envelopeAllocatedCents,
          ),
        )
        .toList();

    await ref.read(budgetRepositoryProvider).createMonthlyPlan(
          year: now.year,
          month: now.month,
          lines: lines,
        );
    if (mounted) context.pop();
  }

  @override
  Widget build(BuildContext context) {
    if (_loading) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }

    return Scaffold(
      appBar: AppBar(title: const Text(S.setupMonth)),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(16),
            child: Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Income this month: ${Money.formatCents(_incomeCents)}'),
                    const SizedBox(height: 4),
                    Text(
                      '${S.availableToBudget}: '
                      '${Money.formatCents(_incomeCents - _totalAllocated)}',
                      style: Theme.of(context).textTheme.titleMedium,
                    ),
                  ],
                ),
              ),
            ),
          ),
          Expanded(
            child: ListView.builder(
              itemCount: _drafts.length,
              itemBuilder: (context, i) {
                final d = _drafts[i];
                return Card(
                  margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
                  child: Padding(
                    padding: const EdgeInsets.all(12),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(d.category.name,
                            style: Theme.of(context).textTheme.titleSmall),
                        Text(
                          'Suggested: ${Money.formatCents(d.suggestedLimitCents)}',
                          style: Theme.of(context).textTheme.bodySmall,
                        ),
                        const SizedBox(height: 8),
                        TextField(
                          decoration: const InputDecoration(labelText: S.limit),
                          keyboardType:
                              const TextInputType.numberWithOptions(decimal: true),
                          controller: TextEditingController(
                            text: Money.centsToInputString(d.limitCents),
                          ),
                          onChanged: (v) {
                            d.limitCents = Money.parseToCents(v) ?? 0;
                            setState(() {});
                          },
                        ),
                        SwitchListTile(
                          contentPadding: EdgeInsets.zero,
                          title: const Text(S.envelopeMode),
                          value: d.isEnvelopeMode,
                          onChanged: (v) => setState(() => d.isEnvelopeMode = v),
                        ),
                        if (d.isEnvelopeMode)
                          TextField(
                            decoration:
                                const InputDecoration(labelText: 'Allocation'),
                            keyboardType: const TextInputType.numberWithOptions(
                              decimal: true,
                            ),
                            controller: TextEditingController(
                              text: Money.centsToInputString(
                                d.envelopeAllocatedCents,
                              ),
                            ),
                            onChanged: (v) {
                              d.envelopeAllocatedCents =
                                  Money.parseToCents(v) ?? 0;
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
          Padding(
            padding: const EdgeInsets.all(16),
            child: FilledButton(
              onPressed: _save,
              child: const Text(S.save),
            ),
          ),
        ],
      ),
    );
  }
}
