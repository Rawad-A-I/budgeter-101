import 'package:drift/drift.dart' hide Column;
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/constants.dart';
import '../../core/date_utils.dart';
import '../../core/money.dart';
import '../../core/widgets/beirut_datetime_picker.dart';
import '../../core/widgets/category_picker_chips.dart';
import '../../data/database/app_database.dart';
import '../../providers/providers.dart';

class TransactionFormScreen extends ConsumerStatefulWidget {
  const TransactionFormScreen({
    super.key,
    this.transactionId,
    this.initialType,
    this.initialAccountId,
  });

  final int? transactionId;
  final String? initialType;
  final int? initialAccountId;

  @override
  ConsumerState<TransactionFormScreen> createState() =>
      _TransactionFormScreenState();
}

class _TransactionFormScreenState extends ConsumerState<TransactionFormScreen> {
  final _amountController = TextEditingController();
  final _toAmountController = TextEditingController();
  final _noteController = TextEditingController();
  TransactionType _type = TransactionType.expense;
  DateTime _dateUtc = AppDateUtils.beirutNow().toUtc();
  int? _accountId;
  int? _categoryId;
  int? _fromAccountId;
  int? _toAccountId;
  bool _loading = true;
  bool _manualToAmount = false;
  Map<int, Account> _accountMap = {};

  @override
  void initState() {
    super.initState();
    if (widget.initialType != null) {
      _type = TransactionType.fromString(widget.initialType!);
    }
    _load();
  }

  Future<void> _load() async {
    if (widget.transactionId == null) {
      final defaultId = widget.initialAccountId ??
          await ref.read(defaultAccountIdProvider.future);
      if (!mounted) return;
      setState(() {
        _accountId = defaultId;
        _loading = false;
      });
      return;
    }

    final txn =
        await ref.read(transactionRepositoryProvider).getById(widget.transactionId!);
    if (!mounted) return;
    if (txn == null) {
      setState(() => _loading = false);
      return;
    }
    setState(() {
      _type = TransactionType.fromString(txn.type);
      _amountController.text = Money.centsToInputString(txn.amountCents);
      if (txn.toAmountCents != null) {
        _toAmountController.text = Money.centsToInputString(txn.toAmountCents!);
        _manualToAmount = true;
      }
      _noteController.text = txn.note;
      _dateUtc = txn.date.toUtc();
      _accountId = txn.accountId;
      _categoryId = txn.categoryId;
      _fromAccountId = txn.fromAccountId;
      _toAccountId = txn.toAccountId;
      _loading = false;
    });
  }

  @override
  void dispose() {
    _amountController.dispose();
    _toAmountController.dispose();
    _noteController.dispose();
    super.dispose();
  }

  String _currencyForAmount() {
    if (_type == TransactionType.transfer) {
      final from = _fromAccountId != null ? _accountMap[_fromAccountId] : null;
      return from?.currencyCode ?? 'USD';
    }
    final account = _accountId != null ? _accountMap[_accountId] : null;
    return account?.currencyCode ?? 'USD';
  }

  String? _toCurrencyCode() {
    final to = _toAccountId != null ? _accountMap[_toAccountId] : null;
    return to?.currencyCode;
  }

  bool get _crossCurrencyTransfer {
    if (_type != TransactionType.transfer) return false;
    final from = _fromAccountId != null ? _accountMap[_fromAccountId] : null;
    final to = _toAccountId != null ? _accountMap[_toAccountId] : null;
    if (from == null || to == null) return false;
    return from.currencyCode != to.currencyCode;
  }

  Future<void> _suggestToAmount() async {
    if (!_crossCurrencyTransfer || _manualToAmount) return;
    final fromCode = _accountMap[_fromAccountId!]!.currencyCode;
    final toCode = _accountMap[_toAccountId!]!.currencyCode;
    final cents = Money.parseToCents(_amountController.text, currencyCode: fromCode);
    if (cents == null || cents <= 0) return;
    final converter = await ref.read(currencyConverterProvider.future);
    if (!mounted) return;
    final converted = converter.convert(
      amountCents: cents,
      fromCode: fromCode,
      toCode: toCode,
      asOf: _dateUtc,
    );
    _toAmountController.text = Money.centsToInputString(
      converted,
      currencyCode: toCode,
    );
  }

  Future<void> _save() async {
    final amountCurrency = _currencyForAmount();
    final cents = Money.parseToCents(_amountController.text,
        currencyCode: amountCurrency);
    if (cents == null || cents <= 0) {
      _showError('Enter a valid amount');
      return;
    }

    int? toAmountCents;
    if (_crossCurrencyTransfer) {
      final toCode = _toCurrencyCode()!;
      toAmountCents = Money.parseToCents(_toAmountController.text,
          currencyCode: toCode);
      if (toAmountCents == null || toAmountCents <= 0) {
        _showError('Enter a valid received amount');
        return;
      }
    }

    final repo = ref.read(transactionRepositoryProvider);

    try {
      if (widget.transactionId == null) {
        await repo.createTransaction(
          type: _type,
          amountCents: cents,
          date: _dateUtc,
          note: _noteController.text.trim(),
          accountId: _type == TransactionType.transfer ? null : _accountId,
          categoryId: _type == TransactionType.transfer ? null : _categoryId,
          fromAccountId:
              _type == TransactionType.transfer ? _fromAccountId : null,
          toAccountId: _type == TransactionType.transfer ? _toAccountId : null,
          toAmountCents: toAmountCents,
        );
      } else {
        final existing = await repo.getById(widget.transactionId!);
        if (existing == null) return;
        await repo.updateTransaction(
          existing.copyWith(
            type: _type.name,
            amountCents: cents,
            date: _dateUtc,
            note: _noteController.text.trim(),
            accountId: Value(
              _type == TransactionType.transfer ? null : _accountId,
            ),
            categoryId: Value(
              _type == TransactionType.transfer ? null : _categoryId,
            ),
            fromAccountId: Value(
              _type == TransactionType.transfer ? _fromAccountId : null,
            ),
            toAccountId: Value(
              _type == TransactionType.transfer ? _toAccountId : null,
            ),
            toAmountCents: Value(toAmountCents),
            updatedAt: DateTime.now(),
          ),
        );
      }
      if (mounted) context.pop();
    } on ArgumentError catch (e) {
      _showError(e.message ?? 'Invalid transaction');
    }
  }

  void _showError(String msg) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(msg)));
  }

  @override
  Widget build(BuildContext context) {
    if (_loading) {
      return const Scaffold(
        body: Center(child: CircularProgressIndicator()),
      );
    }

    final accounts = ref.watch(activeAccountsProvider);
    accounts.whenData((list) {
      _accountMap = {for (final a in list) a.id: a};
    });
    final amountCurrency = _currencyForAmount();
    final categories = _type == TransactionType.income
        ? ref.watch(incomeCategoriesHierarchyProvider)
        : ref.watch(expenseCategoriesHierarchyProvider);

    return Scaffold(
      appBar: AppBar(
        title: Text(widget.transactionId == null ? 'Add' : 'Edit'),
        actions: [
          TextButton(onPressed: _save, child: const Text('Save')),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          SegmentedButton<TransactionType>(
            segments: TransactionType.values
                .map((t) => ButtonSegment(value: t, label: Text(t.label)))
                .toList(),
            selected: {_type},
            onSelectionChanged: (s) => setState(() => _type = s.first),
          ),
          const SizedBox(height: 16),
          TextField(
            controller: _amountController,
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            onChanged: (_) => _suggestToAmount(),
            decoration: InputDecoration(
              labelText:
                  _type == TransactionType.transfer ? 'Amount sent' : 'Amount',
              prefixText: '${Money.symbolFor(amountCurrency)} ',
              border: const OutlineInputBorder(),
            ),
          ),
          if (_crossCurrencyTransfer) ...[
            const SizedBox(height: 12),
            TextField(
              controller: _toAmountController,
              keyboardType:
                  const TextInputType.numberWithOptions(decimal: true),
              onChanged: (_) => _manualToAmount = true,
              decoration: InputDecoration(
                labelText: 'Amount received',
                prefixText: '${Money.symbolFor(_toCurrencyCode()!)} ',
                border: const OutlineInputBorder(),
              ),
            ),
          ],
          const SizedBox(height: 12),
          ListTile(
            title: const Text('Date & time (Beirut)'),
            subtitle: Text(AppDateUtils.formatBeirutDateTime(_dateUtc)),
            trailing: const Icon(Icons.calendar_today),
            onTap: () async {
              final picked = await pickBeirutDateTime(
                context,
                initialUtc: _dateUtc,
              );
              if (picked != null) setState(() => _dateUtc = picked);
            },
          ),
          TextField(
            controller: _noteController,
            decoration: const InputDecoration(
              labelText: 'Note',
              border: OutlineInputBorder(),
            ),
          ),
          const SizedBox(height: 16),
          if (_type == TransactionType.transfer) ...[
            accounts.when(
              data: (list) => DropdownButtonFormField<int>(
                value: _fromAccountId,
                decoration: const InputDecoration(labelText: 'From account'),
                items: list
                    .map((a) =>
                        DropdownMenuItem(value: a.id, child: Text(a.name)))
                    .toList(),
                onChanged: (v) => setState(() {
                  _fromAccountId = v;
                  _manualToAmount = false;
                }),
              ),
              loading: () => const LinearProgressIndicator(),
              error: (e, _) => Text('$e'),
            ),
            const SizedBox(height: 12),
            accounts.when(
              data: (list) => DropdownButtonFormField<int>(
                value: _toAccountId,
                decoration: const InputDecoration(labelText: 'To account'),
                items: list
                    .map((a) =>
                        DropdownMenuItem(value: a.id, child: Text(a.name)))
                    .toList(),
                onChanged: (v) => setState(() {
                  _toAccountId = v;
                  _manualToAmount = false;
                }),
              ),
              loading: () => const LinearProgressIndicator(),
              error: (e, _) => Text('$e'),
            ),
          ] else ...[
            accounts.when(
              data: (list) => DropdownButtonFormField<int>(
                value: _accountId,
                decoration: const InputDecoration(labelText: 'Account'),
                items: list
                    .map((a) =>
                        DropdownMenuItem(value: a.id, child: Text(a.name)))
                    .toList(),
                onChanged: (v) => setState(() => _accountId = v),
              ),
              loading: () => const LinearProgressIndicator(),
              error: (e, _) => Text('$e'),
            ),
            const SizedBox(height: 12),
            categories.when(
              data: (rows) => CategoryPickerChips(
                rows: rows,
                selectedId: _categoryId,
                onSelected: (id) => setState(() => _categoryId = id),
              ),
              loading: () => const LinearProgressIndicator(),
              error: (e, _) => Text('$e'),
            ),
          ],
        ],
      ),
    );
  }
}
