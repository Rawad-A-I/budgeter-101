import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/color_utils.dart';
import '../../providers/providers.dart';

class CategoriesScreen extends ConsumerWidget {
  const CategoriesScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final categories = ref.watch(allCategoriesHierarchyProvider);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Categories'),
        actions: [
          IconButton(
            icon: const Icon(Icons.add),
            onPressed: () => context.push('/categories/new'),
          ),
        ],
      ),
      body: categories.when(
        data: (rows) => ListView.builder(
          itemCount: rows.length,
          itemBuilder: (_, i) {
            final row = rows[i];
            final c = row.category;
            return ListTile(
              contentPadding: EdgeInsets.only(left: 16.0 + row.depth * 20, right: 16),
              leading: CircleAvatar(backgroundColor: colorFromHex(c.color)),
              title: Text(c.name),
              subtitle: Text(
                row.depth == 0 ? c.type : '${c.type} · subcategory',
              ),
              trailing: row.depth == 0
                  ? IconButton(
                      icon: const Icon(Icons.add),
                      tooltip: 'Add subcategory',
                      onPressed: () => context.push(
                        '/categories/new?parentId=${c.id}',
                      ),
                    )
                  : null,
              onTap: () => context.push('/categories/${c.id}'),
            );
          },
        ),
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => Center(child: Text('Error: $e')),
      ),
    );
  }
}
