import 'package:drift/drift.dart' hide Column;
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/constants.dart';
import '../../core/money.dart';
import '../../core/widgets/currency_picker.dart';
import '../../providers/providers.dart';
import '../../data/database/app_database.dart';
import '../../data/repositories/account_repository.dart';

class AccountFormScreen extends ConsumerStatefulWidget {
  const AccountFormScreen({super.key, this.accountId});

  final int? accountId;

  @override
  ConsumerState<AccountFormScreen> createState() => _AccountFormScreenState();
}

class _AccountFormScreenState extends ConsumerState<AccountFormScreen> {
  final _nameController = TextEditingController();
  final _balanceController = TextEditingController(text: '0');
  AccountType _type = AccountType.cash;
  String _currencyCode = 'USD';
  bool _archived = false;
  bool _loading = true;
  bool _hasTransactions = false;
  Account? _existing;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    if (widget.accountId == null) {
      final base = await ref.read(settingsRepositoryProvider).getBaseCurrency();
      if (!mounted) return;
      setState(() {
        _currencyCode = base;
        _loading = false;
      });
      return;
    }
    final db = ref.read(databaseProvider);
    final account = await db.accountsDao.getAccount(widget.accountId!);
    if (!mounted) return;
    if (account == null) {
      setState(() => _loading = false);
      return;
    }
    final count = await db.accountsDao.countTransactionsForAccount(widget.accountId!);
    if (!mounted) return;
    setState(() {
      _existing = account;
      _nameController.text = account.name;
      _balanceController.text = Money.centsToInputString(
        account.openingBalanceCents,
        currencyCode: account.currencyCode,
      );
      _type = AccountType.values.byName(account.type);
      _currencyCode = account.currencyCode;
      _archived = account.isArchived;
      _hasTransactions = count > 0;
      _loading = false;
    });
  }

  @override
  void dispose() {
    _nameController.dispose();
    _balanceController.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    final name = _nameController.text.trim();
    if (name.isEmpty) return;
    final cents = Money.parseToCents(_balanceController.text,
        currencyCode: _currencyCode) ?? 0;
    final repo = ref.read(accountRepositoryProvider);

    if (widget.accountId == null) {
      await repo.createAccount(
        name: name,
        type: _type,
        openingBalanceCents: cents,
        currencyCode: _currencyCode,
      );
    } else if (_existing != null) {
      await repo.updateAccount(_existing!.copyWith(
        name: name,
        type: _type.name,
        openingBalanceCents: cents,
        currencyCode: _currencyCode,
        isArchived: _archived,
      ));
    }
    if (mounted) context.pop();
  }

  Future<void> _archive() async {
    if (widget.accountId == null) return;
    if (_hasTransactions) {
      setState(() => _archived = true);
      await _save();
      return;
    }
    final repo = ref.read(accountRepositoryProvider);
    await repo.deleteOrArchive(widget.accountId!);
    if (mounted) context.pop();
  }

  @override
  Widget build(BuildContext context) {
    if (_loading) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }

    return Scaffold(
      appBar: AppBar(
        title: Text(widget.accountId == null ? 'New account' : 'Edit account'),
        actions: [
          TextButton(onPressed: _save, child: const Text('Save')),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          TextField(
            controller: _nameController,
            decoration: const InputDecoration(
              labelText: 'Name',
              border: OutlineInputBorder(),
            ),
          ),
          const SizedBox(height: 12),
          DropdownButtonFormField<AccountType>(
            value: _type,
            decoration: const InputDecoration(labelText: 'Type'),
            items: AccountType.values
                .map((t) =>
                    DropdownMenuItem(value: t, child: Text(t.label)))
                .toList(),
            onChanged: (v) => setState(() => _type = v ?? AccountType.cash),
          ),
          const SizedBox(height: 12),
          IgnorePointer(
            ignoring: _hasTransactions,
            child: Opacity(
              opacity: _hasTransactions ? 0.6 : 1,
              child: CurrencyPicker(
                value: _currencyCode,
                onChanged: (v) => setState(() => _currencyCode = v),
              ),
            ),
          ),
          if (_hasTransactions)
            Padding(
              padding: const EdgeInsets.only(top: 4),
              child: Text(
                'Currency cannot change after transactions exist.',
                style: Theme.of(context).textTheme.bodySmall,
              ),
            ),
          const SizedBox(height: 12),
          TextField(
            controller: _balanceController,
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            decoration: InputDecoration(
              labelText: 'Opening balance',
              prefixText: '${Money.symbolFor(_currencyCode)} ',
              border: const OutlineInputBorder(),
            ),
          ),
          if (widget.accountId != null) ...[
            const SizedBox(height: 16),
            SwitchListTile(
              title: const Text('Archived'),
              value: _archived,
              onChanged: (v) => setState(() => _archived = v),
            ),
            OutlinedButton(
              onPressed: _archive,
              child: Text(_hasTransactions ? 'Archive account' : 'Delete account'),
            ),
          ],
        ],
      ),
    );
  }
}
