import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/constants.dart';
import '../../core/date_utils.dart';
import '../../core/money.dart';
import '../../core/widgets/transaction_type_picker.dart';
import '../../data/database/app_database.dart';
import '../../providers/providers.dart';
class DashboardScreen extends ConsumerStatefulWidget {
  const DashboardScreen({super.key});

  @override
  ConsumerState<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends ConsumerState<DashboardScreen> {
  bool _autoSelectHandled = false;

  void _ensureAccountSelection(List<Account> accounts, int? selectedId) {
    if (_autoSelectHandled || accounts.isEmpty) return;

    final activeIds = accounts.map((a) => a.id).toSet();
    final selectedValid = selectedId != null && activeIds.contains(selectedId);

    if (!selectedValid) {
      _autoSelectHandled = true;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        if (accounts.length == 1) {
          selectDashboardAccount(ref, accounts.first.id);
        } else if (selectedId != null) {
          selectDashboardAccount(ref, null);
        }
      });
      return;
    }

    if (accounts.length == 1 && selectedId == null) {
      _autoSelectHandled = true;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) selectDashboardAccount(ref, accounts.first.id);
      });
    }
  }

  Future<void> _openTransactionForm(int? accountId) async {
    final type = await showTransactionTypePicker(context);
    if (type == null || !mounted) return;
    final params = <String, String>{'type': type.value};
    if (accountId != null) params['accountId'] = accountId.toString();
    if (!mounted) return;
    context.push(Uri(path: '/transaction/new', queryParameters: params).toString());
  }
  @override
  Widget build(BuildContext context) {
    final netWorth = ref.watch(netWorthProvider);
    final baseCurrency = ref.watch(baseCurrencyProvider);
    final accounts = ref.watch(activeAccountsProvider);
    final recent = ref.watch(recentTransactionsProvider);
    final selectedId = ref.watch(selectedAccountIdProvider);

    ref.listen(activeAccountsProvider, (_, next) {
      next.whenData((list) {
        final currentSelected = ref.read(selectedAccountIdProvider);
        _ensureAccountSelection(list, currentSelected);
      });
    });

    accounts.whenData((list) {
      _ensureAccountSelection(list, selectedId);
    });

    final selectedAccount = accounts.maybeWhen(
      data: (list) {
        if (selectedId == null) return null;
        for (final a in list) {
          if (a.id == selectedId) return a;
        }
        return null;
      },
      orElse: () => null,
    );

    return Scaffold(
      appBar: AppBar(title: const Text('Budgeter 101')),
      floatingActionButton: accounts.maybeWhen(
        data: (list) => list.isEmpty
            ? null
            : FloatingActionButton.extended(
                heroTag: 'dashboard-fab',
                onPressed: () => _openTransactionForm(selectedId),
                icon: const Icon(Icons.add),
                label: const Text('Transaction'),
              ),
        orElse: () => FloatingActionButton.extended(
          heroTag: 'dashboard-fab',
          onPressed: () => _openTransactionForm(selectedId),
          icon: const Icon(Icons.add),
          label: const Text('Transaction'),
        ),
      ),
      body: RefreshIndicator(
        onRefresh: () async {
          ref.invalidate(netWorthProvider);
          ref.invalidate(recentTransactionsProvider);
        },
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            accounts.when(
              data: (list) {
                if (list.isEmpty) {
                  return Card(
                    child: ListTile(
                      title: const Text('No accounts yet'),
                      subtitle: const Text('Create one in More → Accounts'),
                      trailing: TextButton(
                        onPressed: () => context.push('/accounts/new'),
                        child: const Text('Add account'),
                      ),
                    ),
                  );
                }
                return _AccountSwitcher(
                  accounts: list,
                  selectedId: selectedId,
                  onSelected: (id) => selectDashboardAccount(ref, id),
                );
              },
              loading: () => const SizedBox.shrink(),
              error: (_, __) => const SizedBox.shrink(),
            ),
            const SizedBox(height: 16),
            Card(
              child: Padding(
                padding: const EdgeInsets.all(20),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      selectedAccount == null ? 'Net worth' : selectedAccount.name,
                      style: Theme.of(context).textTheme.labelLarge,
                    ),
                    if (selectedAccount != null) ...[
                      const SizedBox(height: 4),
                      Text(
                        AccountType.fromString(selectedAccount.type).label,
                        style: Theme.of(context).textTheme.bodySmall,
                      ),
                    ],
                    const SizedBox(height: 8),
                    if (selectedAccount == null)
                      netWorth.when(
                        data: (cents) => Text(
                          Money.format(
                            cents,
                            currencyCode: baseCurrency.valueOrNull ?? 'USD',
                          ),
                          style: Theme.of(context).textTheme.headlineMedium,
                        ),
                        loading: () => const CircularProgressIndicator(),
                        error: (e, _) => Text('Error: $e'),
                      )
                    else
                      _AccountBalanceTile(
                        accountId: selectedAccount.id,
                        name: selectedAccount.name,
                        currencyCode: selectedAccount.currencyCode,
                        showName: false,
                        style: Theme.of(context).textTheme.headlineMedium,
                      ),
                  ],
                ),
              ),
            ),
            if (selectedAccount == null) ...[
              const SizedBox(height: 16),
              Text('Accounts', style: Theme.of(context).textTheme.titleMedium),
              const SizedBox(height: 8),
              accounts.when(
                data: (list) {
                  if (list.isEmpty) return const SizedBox.shrink();
                return Column(
                  children: list.map((a) {
                    return _AccountBalanceTile(
                      accountId: a.id,
                      name: a.name,
                      currencyCode: a.currencyCode,
                    );
                  }).toList(),
                );
                },
                loading: () => const Center(child: CircularProgressIndicator()),
                error: (e, _) => Text('Error: $e'),
              ),
            ],
            const SizedBox(height: 16),
            Row(
              children: [
                Text('Recent', style: Theme.of(context).textTheme.titleMedium),
                if (selectedAccount != null) ...[
                  const SizedBox(width: 8),
                  Flexible(
                    child: Text(
                      '· ${selectedAccount.name}',
                      overflow: TextOverflow.ellipsis,
                      style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                            color: Theme.of(context).colorScheme.outline,
                          ),
                    ),
                  ),
                ],
              ],
            ),
            const SizedBox(height: 8),
            recent.when(
              data: (txns) {
                if (txns.isEmpty) {
                  return Card(
                    child: ListTile(
                      title: const Text('No transactions yet'),
                      subtitle: accounts.maybeWhen(
                        data: (list) => list.isEmpty
                            ? null
                            : const Text('Tap Transaction to log your first one'),
                        orElse: () => null,
                      ),
                      trailing: accounts.maybeWhen(
                        data: (list) => list.isEmpty
                            ? null
                            : TextButton(
                                onPressed: () => _openTransactionForm(selectedId),
                                child: const Text('Add transaction'),
                              ),                        orElse: () => null,
                      ),
                    ),
                  );
                }
                return Column(
                  children: txns.map((t) {
                    final isExpense = t.type == 'expense';
                    return Card(
                      child: ListTile(
                        title: Text(t.note.isEmpty ? t.type : t.note),
                        subtitle: Text(AppDateUtils.formatBeirutDateTime(t.date)),                        trailing: Text(
                          Money.formatSigned(t.amountCents, expense: isExpense),
                          style: TextStyle(
                            color: isExpense ? Colors.red : Colors.green,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        onTap: () => context.push('/transaction/${t.id}'),
                      ),
                    );
                  }).toList(),
                );
              },
              loading: () => const CircularProgressIndicator(),
              error: (e, _) => Text('Error: $e'),
            ),
          ],
        ),
      ),
    );
  }
}

class _AccountSwitcher extends StatelessWidget {
  const _AccountSwitcher({
    required this.accounts,
    required this.selectedId,
    required this.onSelected,
  });

  final List<Account> accounts;
  final int? selectedId;
  final ValueChanged<int?> onSelected;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 48,
      child: ListView(
        scrollDirection: Axis.horizontal,
        children: [
          if (accounts.length > 1)
            FilterChip(
              label: const Text('All'),
              selected: selectedId == null,
              onSelected: (_) => onSelected(null),
            ),
          ...accounts.map((a) {
            final type = AccountType.fromString(a.type);
            return Padding(
              padding: EdgeInsets.only(left: accounts.length > 1 ? 8 : 0),
              child: FilterChip(
                label: Text(a.name),
                selected: selectedId == a.id,
                tooltip: type.label,
                onSelected: (_) => onSelected(a.id),
              ),
            );
          }),
        ],
      ),
    );
  }
}

class _AccountBalanceTile extends ConsumerWidget {
  const _AccountBalanceTile({
    required this.accountId,
    required this.name,
    this.currencyCode = 'USD',
    this.showName = true,
    this.style,
  });

  final int accountId;
  final String name;
  final String currencyCode;
  final bool showName;
  final TextStyle? style;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final balance = ref.watch(accountBalanceProvider(accountId));
    final balanceWidget = balance.when(
      data: (cents) => Text(
        Money.format(cents, currencyCode: currencyCode),
        style: style ?? const TextStyle(fontWeight: FontWeight.w600),
      ),
      loading: () => style != null
          ? const SizedBox(
              width: 24,
              height: 24,
              child: CircularProgressIndicator(strokeWidth: 2),
            )
          : const SizedBox(
              width: 16,
              height: 16,
              child: CircularProgressIndicator(strokeWidth: 2),
            ),
      error: (e, _) => const Icon(Icons.error_outline),
    );

    if (!showName) return balanceWidget;

    return Card(
      child: ListTile(
        title: Text(name),
        trailing: balanceWidget,
      ),
    );
  }
}
