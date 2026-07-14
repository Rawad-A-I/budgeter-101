import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/color_utils.dart';
import '../../providers/providers.dart';

class AccountsScreen extends ConsumerWidget {
  const AccountsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final accounts = ref.watch(allAccountsProvider);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Accounts'),
        actions: [
          IconButton(
            icon: const Icon(Icons.add),
            onPressed: () => context.push('/accounts/new'),
          ),
        ],
      ),
      body: accounts.when(
        data: (list) {
          if (list.isEmpty) {
            return const Center(child: Text('No accounts yet'));
          }
          return ListView.builder(
            itemCount: list.length,
            itemBuilder: (_, i) {
              final a = list[i];
              return ListTile(
                leading: CircleAvatar(
                  backgroundColor: colorFromHex(a.color),
                  child: const Icon(Icons.account_balance_wallet, color: Colors.white),
                ),
                title: Text(a.name),
                subtitle: Text('${a.type}${a.isArchived ? ' (archived)' : ''}'),
                onTap: () => context.push('/accounts/${a.id}'),
              );
            },
          );
        },
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => Center(child: Text('Error: $e')),
      ),
    );
  }
}
