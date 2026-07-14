import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/money.dart';
import '../../data/database/daos/budgets_dao.dart';
import '../../providers/providers.dart';

class EnvelopeMoveScreen extends ConsumerStatefulWidget {
  const EnvelopeMoveScreen({super.key});

  @override
  ConsumerState<EnvelopeMoveScreen> createState() =>
      _EnvelopeMoveScreenState();
}

class _EnvelopeMoveScreenState extends ConsumerState<EnvelopeMoveScreen> {
  int? _fromCategoryId;
  int? _toCategoryId;
  final _amountController = TextEditingController();
  List<BudgetLineWithCategory> _lines = [];
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final now = DateTime.now();
    final lines = await ref
        .read(budgetRepositoryProvider)
        .watchLines(now.year, now.month)
        .first;
    final envelopeLines = lines.where((l) => l.line.isEnvelopeMode).toList();
    setState(() {
      _lines = envelopeLines;
      _loading = false;
    });
  }

  @override
  void dispose() {
    _amountController.dispose();
    super.dispose();
  }

  Future<void> _move() async {
    final cents = Money.parseToCents(_amountController.text);
    if (cents == null || cents <= 0) return;
    if (_fromCategoryId == null || _toCategoryId == null) return;
    if (_fromCategoryId == _toCategoryId) return;

    final now = DateTime.now();
    try {
      await ref.read(budgetRepositoryProvider).moveEnvelopeMoney(
            year: now.year,
            month: now.month,
            fromCategoryId: _fromCategoryId!,
            toCategoryId: _toCategoryId!,
            amountCents: cents,
          );
      if (mounted) context.pop();
    } on StateError catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(e.message)));
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_loading) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }

    if (_lines.length < 2) {
      return Scaffold(
        appBar: AppBar(title: const Text('Move envelope money')),
        body: const Center(
          child: Text('Need at least two envelope categories'),
        ),
      );
    }

    return Scaffold(
      appBar: AppBar(
        title: const Text('Move envelope money'),
        actions: [TextButton(onPressed: _move, child: const Text('Move'))],
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          DropdownButtonFormField<int>(
            decoration: const InputDecoration(labelText: 'From'),
            items: _lines
                .map((l) => DropdownMenuItem(
                      value: l.line.categoryId,
                      child: Text(l.categoryName),
                    ))
                .toList(),
            onChanged: (v) => setState(() => _fromCategoryId = v),
          ),
          const SizedBox(height: 12),
          DropdownButtonFormField<int>(
            decoration: const InputDecoration(labelText: 'To'),
            items: _lines
                .map((l) => DropdownMenuItem(
                      value: l.line.categoryId,
                      child: Text(l.categoryName),
                    ))
                .toList(),
            onChanged: (v) => setState(() => _toCategoryId = v),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _amountController,
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            decoration: const InputDecoration(
              labelText: 'Amount',
              prefixText: r'$ ',
              border: OutlineInputBorder(),
            ),
          ),
        ],
      ),
    );
  }
}
