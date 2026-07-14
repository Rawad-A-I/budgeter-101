import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/constants.dart';
import '../../core/date_utils.dart';
import '../../core/money.dart';
import '../../core/widgets/category_picker_chips.dart';
import '../../data/database/app_database.dart';
import '../../domain/models/category_hierarchy.dart';
import '../../domain/planned/planned_occurrence.dart';
import '../../domain/planned/planned_weekdays.dart';
import '../../providers/providers.dart';

class PlannedTransactionFormScreen extends ConsumerStatefulWidget {
  const PlannedTransactionFormScreen({super.key, this.plannedId});

  final int? plannedId;

  @override
  ConsumerState<PlannedTransactionFormScreen> createState() =>
      _PlannedTransactionFormScreenState();
}

class _PlannedTransactionFormScreenState
    extends ConsumerState<PlannedTransactionFormScreen> {
  final _amountController = TextEditingController();
  final _titleController = TextEditingController();
  TransactionType _type = TransactionType.expense;
  PlannedOccurrence _occurrence = PlannedOccurrence.monthly;
  DateTime _startDate = DateTime.now();
  DateTime? _endDate;
  int? _accountId;
  int? _categoryId;
  bool _hasEndDate = false;
  bool _loading = true;
  PlannedTransaction? _existing;
  String _amountCurrency = 'USD';
  int _weekdaysMask = 0;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    if (widget.plannedId == null) {
      final defaultId = await ref.read(defaultAccountIdProvider.future);
      if (!mounted) return;
      setState(() {
        _accountId = defaultId;
        _loading = false;
      });
      return;
    }

    final item = await ref
        .read(plannedTransactionRepositoryProvider)
        .getById(widget.plannedId!);
    if (!mounted) return;
    if (item == null) {
      setState(() => _loading = false);
      return;
    }

    final account =
        await ref.read(accountRepositoryProvider).getAccount(item.accountId);
    if (!mounted) return;
    setState(() {
      _existing = item;
      _type = TransactionType.fromString(item.type);
      _occurrence = PlannedOccurrence.fromString(item.occurrence);
      _amountController.text = Money.centsToInputString(
        item.amountCents,
        currencyCode: account?.currencyCode ?? 'USD',
      );
      _titleController.text = item.title;
      _startDate = item.startDate;
      _endDate = item.endDate;
      _hasEndDate = item.endDate != null;
      _accountId = item.accountId;
      _categoryId = item.categoryId;
      _amountCurrency = account?.currencyCode ?? 'USD';
      _weekdaysMask = item.weekdaysMask != 0
          ? item.weekdaysMask
          : PlannedWeekdays.bitForWeekday(item.startDate.weekday);
      _loading = false;
    });
  }

  @override
  void dispose() {
    _amountController.dispose();
    _titleController.dispose();
    super.dispose();
  }

  Future<void> _pickDate({
    required bool isStart,
  }) async {
    final initial = isStart ? _startDate : (_endDate ?? _startDate);
    final picked = await showDatePicker(
      context: context,
      initialDate: initial,
      firstDate: DateTime(2000),
      lastDate: DateTime(2100),
    );
    if (picked == null || !mounted) return;
    setState(() {
      if (isStart) {
        _startDate = picked;
        if (_occurrence == PlannedOccurrence.weekly && _weekdaysMask == 0) {
          _weekdaysMask = PlannedWeekdays.bitForWeekday(picked.weekday);
        }
      } else {
        _endDate = picked;
      }
    });
  }

  Future<void> _save() async {
    final cents = Money.parseToCents(
      _amountController.text,
      currencyCode: _amountCurrency,
    );
    if (cents == null || cents <= 0) {
      _showError('Enter a valid amount');
      return;
    }
    if (_accountId == null) {
      _showError('Select an account');
      return;
    }
    if (_type == TransactionType.expense && _categoryId == null) {
      _showError('Select a category for expenses');
      return;
    }
    if (_occurrence == PlannedOccurrence.weekly && _weekdaysMask == 0) {
      _showError('Select at least one day of the week');
      return;
    }

    final repo = ref.read(plannedTransactionRepositoryProvider);
    final endDate = _occurrence == PlannedOccurrence.once || !_hasEndDate
        ? null
        : _endDate;
    final weekdaysMask =
        _occurrence == PlannedOccurrence.weekly ? _weekdaysMask : 0;

    try {
      if (_existing == null) {
        await repo.create(
          type: _type,
          amountCents: cents,
          accountId: _accountId!,
          categoryId: _categoryId,
          title: _titleController.text.trim(),
          occurrence: _occurrence,
          startDate: _startDate,
          endDate: endDate,
          weekdaysMask: weekdaysMask,
        );
      } else {
        await repo.update(
          existing: _existing!,
          type: _type,
          amountCents: cents,
          accountId: _accountId!,
          categoryId: _categoryId,
          title: _titleController.text.trim(),
          occurrence: _occurrence,
          startDate: _startDate,
          endDate: endDate,
          weekdaysMask: weekdaysMask,
        );
      }
      if (mounted) context.pop();
    } catch (e) {
      _showError('$e');
    }
  }

  Future<void> _delete() async {
    if (_existing == null) return;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Delete planned item?'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancel')),
          FilledButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('Delete')),
        ],
      ),
    );
    if (confirmed != true) return;
    await ref
        .read(plannedTransactionRepositoryProvider)
        .delete(_existing!.id);
    if (mounted) context.pop();
  }

  void _showError(String msg) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(msg)));
  }

  void _syncAmountCurrency(List<Account> accounts) {
    if (_accountId == null) return;
    final account = accounts.where((a) => a.id == _accountId).firstOrNull;
    if (account != null && account.currencyCode != _amountCurrency) {
      _amountCurrency = account.currencyCode;
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_loading) {
      return const Scaffold(
        body: Center(child: CircularProgressIndicator()),
      );
    }

    final accounts = ref.watch(activeAccountsProvider);
    accounts.whenData(_syncAmountCurrency);

    final categories = _type == TransactionType.income
        ? ref.watch(incomeCategoriesProvider)
        : ref.watch(expenseCategoriesProvider);

    return Scaffold(
      appBar: AppBar(
        title: Text(widget.plannedId == null ? 'Plan transaction' : 'Edit plan'),
        actions: [
          if (_existing != null)
            IconButton(
              icon: const Icon(Icons.delete_outline),
              onPressed: _delete,
            ),
          TextButton(onPressed: _save, child: const Text('Save')),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          SegmentedButton<TransactionType>(
            segments: const [
              ButtonSegment(
                value: TransactionType.income,
                label: Text('Income'),
              ),
              ButtonSegment(
                value: TransactionType.expense,
                label: Text('Expense'),
              ),
            ],
            selected: {_type},
            onSelectionChanged: (s) => setState(() {
              _type = s.first;
              _categoryId = null;
            }),
          ),
          const SizedBox(height: 16),
          TextField(
            controller: _amountController,
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            decoration: InputDecoration(
              labelText: 'Amount',
              prefixText: '${Money.symbolFor(_amountCurrency)} ',
              border: const OutlineInputBorder(),
            ),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _titleController,
            decoration: const InputDecoration(
              labelText: 'Title / note',
              border: OutlineInputBorder(),
            ),
          ),
          const SizedBox(height: 16),
          Text('Occurrence', style: Theme.of(context).textTheme.titleSmall),
          const SizedBox(height: 8),
          SegmentedButton<PlannedOccurrence>(
            segments: PlannedOccurrence.values
                .map((o) => ButtonSegment(value: o, label: Text(o.label)))
                .toList(),
            selected: {_occurrence},
            onSelectionChanged: (s) => setState(() {
              _occurrence = s.first;
              if (_occurrence == PlannedOccurrence.weekly &&
                  _weekdaysMask == 0) {
                _weekdaysMask =
                    PlannedWeekdays.bitForWeekday(_startDate.weekday);
              }
            }),
          ),
          if (_occurrence == PlannedOccurrence.weekly) ...[
            const SizedBox(height: 12),
            Text('Days of week', style: Theme.of(context).textTheme.titleSmall),
            const SizedBox(height: 8),
            Wrap(
              spacing: 6,
              runSpacing: 6,
              children: List.generate(7, (i) {
                final weekday = i + 1;
                final bit = PlannedWeekdays.bitForWeekday(weekday);
                final selected = _weekdaysMask & bit != 0;
                return FilterChip(
                  label: Text(PlannedWeekdays.shortLabels[i]),
                  selected: selected,
                  onSelected: (on) {
                    setState(() {
                      if (on) {
                        _weekdaysMask |= bit;
                      } else {
                        _weekdaysMask &= ~bit;
                      }
                    });
                  },
                );
              }),
            ),
          ],
          const SizedBox(height: 12),
          ListTile(
            contentPadding: EdgeInsets.zero,
            title: Text(_occurrence == PlannedOccurrence.once
                ? 'Date'
                : 'Start date'),
            subtitle: Text(AppDateUtils.shortDate(_startDate)),
            trailing: const Icon(Icons.calendar_today),
            onTap: () => _pickDate(isStart: true),
          ),
          if (_occurrence != PlannedOccurrence.once) ...[
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              title: const Text('End date (optional)'),
              value: _hasEndDate,
              onChanged: (v) => setState(() {
                _hasEndDate = v;
                if (!v) _endDate = null;
              }),
            ),
            if (_hasEndDate)
              ListTile(
                contentPadding: EdgeInsets.zero,
                title: const Text('End date'),
                subtitle: Text(
                  _endDate == null
                      ? 'Not set'
                      : AppDateUtils.shortDate(_endDate!),
                ),
                trailing: const Icon(Icons.event_busy_outlined),
                onTap: () => _pickDate(isStart: false),
              ),
          ],
          const SizedBox(height: 16),
          accounts.when(
            data: (list) => DropdownButtonFormField<int>(
              value: _accountId,
              decoration: const InputDecoration(labelText: 'Account'),
              items: list
                  .map((a) => DropdownMenuItem(
                        value: a.id,
                        child: Text('${a.name} (${a.currencyCode})'),
                      ))
                  .toList(),
              onChanged: (v) => setState(() {
                _accountId = v;
                final account = list.where((a) => a.id == v).firstOrNull;
                if (account != null) {
                  _amountCurrency = account.currencyCode;
                }
              }),
            ),
            loading: () => const LinearProgressIndicator(),
            error: (e, _) => Text('$e'),
          ),
          const SizedBox(height: 12),
          categories.when(
            data: (list) {
              final rows = flattenCategoryHierarchy(list);
              if (_type == TransactionType.income && rows.isEmpty) {
                return Text(
                  'Category optional for income',
                  style: Theme.of(context).textTheme.bodySmall,
                );
              }
              return CategoryPickerChips(
                rows: rows,
                selectedId: _categoryId,
                onSelected: (id) => setState(() => _categoryId = id),
              );
            },
            loading: () => const LinearProgressIndicator(),
            error: (e, _) => Text('$e'),
          ),
        ],
      ),
    );
  }
}
