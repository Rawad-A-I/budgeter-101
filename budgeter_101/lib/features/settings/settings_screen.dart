import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

class SettingsScreen extends ConsumerWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Scaffold(
      appBar: AppBar(title: const Text('More')),
      body: ListView(
        children: [
          ListTile(
            leading: const Icon(Icons.account_balance_wallet),
            title: const Text('Accounts'),
            onTap: () => context.push('/accounts'),
          ),
          ListTile(
            leading: const Icon(Icons.category),
            title: const Text('Categories'),
            onTap: () => context.push('/categories'),
          ),
          ListTile(
            leading: const Icon(Icons.bar_chart),
            title: const Text('Reports'),
            onTap: () => context.push('/reports'),
          ),
          ListTile(
            leading: const Icon(Icons.currency_exchange),
            title: const Text('Currency & rates'),
            onTap: () => context.push('/settings/currency'),
          ),
          ListTile(
            leading: const Icon(Icons.upload_file),
            title: const Text('Export data'),
            onTap: () => context.push('/export'),
          ),
          ListTile(
            leading: const Icon(Icons.lock),
            title: const Text('App lock (PIN)'),
            onTap: () => context.push('/pin?setup=true'),
          ),
        ],
      ),
    );
  }
}
