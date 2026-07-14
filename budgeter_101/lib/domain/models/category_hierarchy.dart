import '../../data/database/app_database.dart';

class CategoryRow {
  CategoryRow({required this.category, required this.depth});

  final Category category;
  final int depth;

  String get indentedName => '${'  ' * depth}${category.name}';
}

List<CategoryRow> flattenCategoryHierarchy(List<Category> categories) {
  final byParent = <int?, List<Category>>{};
  for (final c in categories) {
    byParent.putIfAbsent(c.parentId, () => []).add(c);
  }
  for (final list in byParent.values) {
    list.sort((a, b) {
      final order = a.sortOrder.compareTo(b.sortOrder);
      return order != 0 ? order : a.name.compareTo(b.name);
    });
  }

  final rows = <CategoryRow>[];
  void walk(int? parentId, int depth) {
    for (final c in byParent[parentId] ?? const <Category>[]) {
      rows.add(CategoryRow(category: c, depth: depth));
      walk(c.id, depth + 1);
    }
  }

  walk(null, 0);
  return rows;
}

String categoryDisplayName(Category category, Map<int, Category> byId) {
  final parentId = category.parentId;
  if (parentId == null) return category.name;
  final parent = byId[parentId];
  if (parent == null) return category.name;
  return '${parent.name} › ${category.name}';
}

Map<int, Category> categoryById(List<Category> categories) {
  return {for (final c in categories) c.id: c};
}
