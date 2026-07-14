import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/constants.dart';
import '../../data/database/app_database.dart';
import '../../providers/providers.dart';

class CategoryFormScreen extends ConsumerStatefulWidget {
  const CategoryFormScreen({super.key, this.categoryId, this.parentId});

  final int? categoryId;
  final int? parentId;

  @override
  ConsumerState<CategoryFormScreen> createState() => _CategoryFormScreenState();
}

class _CategoryFormScreenState extends ConsumerState<CategoryFormScreen> {
  final _nameController = TextEditingController();
  CategoryType _type = CategoryType.expense;
  bool _archived = false;
  bool _loading = true;
  bool _hasTransactions = false;
  Category? _existing;
  Category? _parent;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final repo = ref.read(categoryRepositoryProvider);

    if (widget.parentId != null) {
      _parent = await repo.getById(widget.parentId!);
      if (_parent != null) {
        _type = CategoryType.fromString(_parent!.type);
      }
    }

    if (widget.categoryId == null) {
      if (!mounted) return;
      setState(() => _loading = false);
      return;
    }

    final cat = await repo.getById(widget.categoryId!);
    final count = await ref
        .read(databaseProvider)
        .categoriesDao
        .countTransactionsForCategory(widget.categoryId!);
    if (cat?.parentId != null) {
      _parent = await repo.getById(cat!.parentId!);
    }
    if (!mounted) return;
    setState(() {
      _existing = cat;
      _nameController.text = cat?.name ?? '';
      _type = CategoryType.fromString(cat?.type ?? 'expense');
      _archived = cat?.isArchived ?? false;
      _hasTransactions = count > 0;
      _loading = false;
    });
  }

  @override
  void dispose() {
    _nameController.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    final name = _nameController.text.trim();
    if (name.isEmpty) return;
    final repo = ref.read(categoryRepositoryProvider);

    try {
      if (widget.categoryId == null) {
        await repo.createCategory(
          name: name,
          type: _type,
          parentId: widget.parentId ?? _parent?.id,
          color: _parent?.color ?? '#2196F3',
          icon: _parent?.icon ?? 'category',
        );
      } else if (_existing != null) {
        await repo.updateCategory(
          _existing!.copyWith(
            name: name,
            type: _type.name,
            isArchived: _archived,
          ),
        );
      }
      if (mounted) context.pop();
    } on ArgumentError catch (e) {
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

    final isSubcategory = widget.parentId != null || _existing?.parentId != null;
    final title = widget.categoryId == null
        ? (isSubcategory ? 'New subcategory' : 'New category')
        : (isSubcategory ? 'Edit subcategory' : 'Edit category');

    return Scaffold(
      appBar: AppBar(
        title: Text(title),
        actions: [TextButton(onPressed: _save, child: const Text('Save'))],
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          if (_parent != null)
            ListTile(
              contentPadding: EdgeInsets.zero,
              title: const Text('Parent category'),
              subtitle: Text(_parent!.name),
            ),
          TextField(
            controller: _nameController,
            decoration: const InputDecoration(
              labelText: 'Name',
              border: OutlineInputBorder(),
            ),
          ),
          const SizedBox(height: 12),
          if (!isSubcategory)
            DropdownButtonFormField<CategoryType>(
              value: _type,
              decoration: const InputDecoration(labelText: 'Type'),
              items: CategoryType.values
                  .map((t) => DropdownMenuItem(value: t, child: Text(t.name)))
                  .toList(),
              onChanged: (v) =>
                  setState(() => _type = v ?? CategoryType.expense),
            ),
          if (widget.categoryId != null)
            SwitchListTile(
              title: const Text('Archived'),
              value: _archived,
              onChanged: (v) => setState(() => _archived = v),
            ),
          if (widget.categoryId != null && _hasTransactions)
            const Padding(
              padding: EdgeInsets.only(top: 8),
              child: Text('Has transactions — archive instead of delete'),
            ),
        ],
      ),
    );
  }
}
