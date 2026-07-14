import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../providers/providers.dart';

class ExportScreen extends ConsumerWidget {
  const ExportScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final export = ref.watch(exportRepositoryProvider);

    return Scaffold(
      appBar: AppBar(title: const Text('Export')),
      body: ListView(
        children: [
          ListTile(
            leading: const Icon(Icons.data_object),
            title: const Text('Export JSON'),
            subtitle: const Text(
                'Full backup of accounts, categories, transactions, budgets'),
            onTap: () async {
              await export.exportJson();
            },
          ),
          ListTile(
            leading: const Icon(Icons.table_chart),
            title: const Text('Export CSV'),
            subtitle: const Text('Transactions only'),
            onTap: () async {
              await export.exportCsv();
            },
          ),
        ],
      ),
    );
  }
}
