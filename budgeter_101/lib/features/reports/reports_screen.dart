import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/color_utils.dart';
import '../../core/date_utils.dart';
import '../../core/money.dart';
import '../../data/database/daos/reports_dao.dart';
import '../../providers/providers.dart';

class ReportsScreen extends ConsumerStatefulWidget {
  const ReportsScreen({super.key});

  @override
  ConsumerState<ReportsScreen> createState() => _ReportsScreenState();
}

class _ReportsScreenState extends ConsumerState<ReportsScreen> {
  DateTime _selectedMonth = DateTime.now();

  @override
  Widget build(BuildContext context) {
    final spending =
        ref.watch(categorySpendingProvider(_selectedMonth));
    final summaries = ref.watch(monthSummariesProvider);
    final baseCurrency = ref.watch(baseCurrencyProvider).valueOrNull ?? 'USD';

    return Scaffold(
      appBar: AppBar(title: const Text('Reports')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Row(
            children: [
              IconButton(
                icon: const Icon(Icons.chevron_left),
                onPressed: () => setState(() {
                  _selectedMonth = DateTime(
                    _selectedMonth.year,
                    _selectedMonth.month - 1,
                    1,
                  );
                }),
              ),
              Expanded(
                child: Text(
                  AppDateUtils.monthLabel(_selectedMonth),
                  textAlign: TextAlign.center,
                  style: Theme.of(context).textTheme.titleMedium,
                ),
              ),
              IconButton(
                icon: const Icon(Icons.chevron_right),
                onPressed: () => setState(() {
                  _selectedMonth = DateTime(
                    _selectedMonth.year,
                    _selectedMonth.month + 1,
                    1,
                  );
                }),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Text('Spending by category',
              style: Theme.of(context).textTheme.titleSmall),
          const SizedBox(height: 8),
          SizedBox(
            height: 220,
            child: spending.when(
              data: (items) {
                if (items.isEmpty) {
                  return const Center(child: Text('No spending this month'));
                }
                final total =
                    items.fold<int>(0, (s, i) => s + i.totalCents);
                return PieChart(
                  PieChartData(
                    sections: items.map((item) {
                      final pct = item.totalCents / total;
                      return PieChartSectionData(
                        value: item.totalCents.toDouble(),
                        title: '${(pct * 100).toStringAsFixed(0)}%',
                        color: colorFromHex(item.color),
                        radius: 80,
                      );
                    }).toList(),
                  ),
                );
              },
              loading: () => const Center(child: CircularProgressIndicator()),
              error: (e, _) => Center(child: Text('$e')),
            ),
          ),
          spending.when(
            data: (items) => Column(
              children: items
                  .map((i) => ListTile(
                        leading: CircleAvatar(backgroundColor: colorFromHex(i.color)),
                        title: Text(i.categoryName),
                        trailing: Text(
                          Money.format(i.totalCents, currencyCode: baseCurrency),
                        ),
                      ))
                  .toList(),
            ),
            loading: () => const SizedBox.shrink(),
            error: (_, __) => const SizedBox.shrink(),
          ),
          const SizedBox(height: 24),
          Text('Income vs expense (6 months)',
              style: Theme.of(context).textTheme.titleSmall),
          const SizedBox(height: 8),
          SizedBox(
            height: 220,
            child: summaries.when(
              data: (months) {
                if (months.isEmpty) {
                  return const Center(child: Text('No data'));
                }
                    final maxVal = months
                        .map((m) => m.incomeCents > m.expenseCents
                            ? m.incomeCents
                            : m.expenseCents)
                    .reduce((a, b) => a > b ? a : b)
                    .toDouble();

                return BarChart(
                  BarChartData(
                    maxY: maxVal * 1.2,
                    barGroups: List.generate(months.length, (i) {
                      final m = months[i];
                      return BarChartGroupData(
                        x: i,
                        barRods: [
                          BarChartRodData(
                            toY: m.incomeCents.toDouble(),
                            color: Colors.green,
                            width: 8,
                          ),
                          BarChartRodData(
                            toY: m.expenseCents.toDouble(),
                            color: Colors.red,
                            width: 8,
                          ),
                        ],
                      );
                    }),
                  ),
                );
              },
              loading: () => const Center(child: CircularProgressIndicator()),
              error: (e, _) => Center(child: Text('$e')),
            ),
          ),
        ],
      ),
    );
  }
}
