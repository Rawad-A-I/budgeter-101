import 'package:drift/drift.dart';
import '../app_database.dart';
import '../tables/categories.dart';

part 'categories_dao.g.dart';

@DriftAccessor(tables: [Categories])
class CategoriesDao extends DatabaseAccessor<AppDatabase>
    with _$CategoriesDaoMixin {
  CategoriesDao(super.db);

  Stream<List<Category>> watchActiveByType(String type) => (select(categories)
        ..where(
          (c) => c.isArchived.equals(false) & c.type.equals(type),
        )
        ..orderBy([
          (c) => OrderingTerm.asc(c.sortOrder),
          (c) => OrderingTerm.asc(c.name),
        ]))
      .watch();

  Stream<List<Category>> watchAll() => (select(categories)
        ..orderBy([
          (c) => OrderingTerm.asc(c.sortOrder),
          (c) => OrderingTerm.asc(c.name),
        ]))
      .watch();

  Future<List<Category>> getActiveByType(String type) => (select(categories)
        ..where(
          (c) => c.isArchived.equals(false) & c.type.equals(type),
        )
        ..orderBy([
          (c) => OrderingTerm.asc(c.sortOrder),
          (c) => OrderingTerm.asc(c.name),
        ]))
      .get();

  Future<List<Category>> getAll() => (select(categories)
        ..orderBy([
          (c) => OrderingTerm.asc(c.sortOrder),
          (c) => OrderingTerm.asc(c.name),
        ]))
      .get();

  Future<Category?> getById(int id) =>
      (select(categories)..where((c) => c.id.equals(id))).getSingleOrNull();

  Future<List<Category>> getDescendants(int categoryId) async {
    final all = await select(categories).get();
    final byParent = <int?, List<Category>>{};
    for (final c in all) {
      byParent.putIfAbsent(c.parentId, () => []).add(c);
    }

    final result = <Category>[];
    void walk(int parentId) {
      for (final child in byParent[parentId] ?? const <Category>[]) {
        result.add(child);
        walk(child.id);
      }
    }

    walk(categoryId);
    return result;
  }

  Future<bool> wouldCreateCycle(int categoryId, int newParentId) async {
    if (categoryId == newParentId) return true;
    var current = newParentId;
    while (true) {
      if (current == categoryId) return true;
      final cat = await getById(current);
      if (cat == null || cat.parentId == null) return false;
      current = cat.parentId!;
    }
  }

  Future<int> insertCategory(CategoriesCompanion entry) =>
      into(categories).insert(entry);

  Future<bool> updateCategory(CategoriesCompanion entry) =>
      update(categories).replace(entry);

  Future<int> archiveCategory(int id) => (update(categories)
        ..where((c) => c.id.equals(id)))
      .write(const CategoriesCompanion(isArchived: Value(true)));

  Future<int> deleteCategory(int id) =>
      (delete(categories)..where((c) => c.id.equals(id))).go();

  Future<int> countTransactionsForCategory(int categoryId) async {
    final result = await customSelect(
      'SELECT COUNT(*) AS c FROM transactions WHERE category_id = ?',
      variables: [Variable.withInt(categoryId)],
      readsFrom: {db.transactions},
    ).getSingle();
    return result.read<int>('c');
  }

  Future<int> countBudgetLinesForCategory(int categoryId) async {
    final result = await customSelect(
      'SELECT COUNT(*) AS c FROM budget_lines WHERE category_id = ?',
      variables: [Variable.withInt(categoryId)],
      readsFrom: {db.budgetLines},
    ).getSingle();
    return result.read<int>('c');
  }

  Future<void> seedDefaultsIfEmpty() async {
    final count = await (select(categories)).get();
    if (count.isNotEmpty) return;

    final defaults = <(String, String, String, String)>[
      ('Food', 'expense', '#FF9800', 'restaurant'),
      ('Transport', 'expense', '#9C27B0', 'directions_car'),
      ('Rent', 'expense', '#795548', 'home'),
      ('Utilities', 'expense', '#607D8B', 'bolt'),
      ('Entertainment', 'expense', '#E91E63', 'movie'),
      ('Shopping', 'expense', '#3F51B5', 'shopping_bag'),
      ('Health', 'expense', '#4CAF50', 'favorite'),
      ('Salary', 'income', '#2196F3', 'payments'),
      ('Freelance', 'income', '#00BCD4', 'work'),
      ('Other Income', 'income', '#8BC34A', 'attach_money'),
      ('Other Expense', 'expense', '#9E9E9E', 'more_horiz'),
    ];

    var order = 0;
    for (final (name, type, color, icon) in defaults) {
      await into(categories).insert(
        CategoriesCompanion.insert(
          name: name,
          type: type,
          color: Value(color),
          icon: Value(icon),
          sortOrder: Value(order++),
        ),
      );
    }
  }
}
