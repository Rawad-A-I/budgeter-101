import 'package:drift/drift.dart';

import '../database/app_database.dart';
import '../../core/constants.dart';
import '../../domain/models/category_hierarchy.dart';

class CategoryRepository {
  CategoryRepository(this._db);

  final AppDatabase _db;

  Stream<List<Category>> watchActiveByType(CategoryType type) =>
      _db.categoriesDao.watchActiveByType(type.value);

  Stream<List<Category>> watchAll() => _db.categoriesDao.watchAll();

  Future<List<CategoryRow>> getActiveHierarchy(CategoryType type) async {
    final list = await _db.categoriesDao.getActiveByType(type.value);
    return flattenCategoryHierarchy(list);
  }

  Future<List<CategoryRow>> getAllHierarchy() async {
    final list = await _db.categoriesDao.getAll();
    return flattenCategoryHierarchy(list);
  }

  Future<Category?> getById(int id) => _db.categoriesDao.getById(id);

  Future<int> createCategory({
    required String name,
    required CategoryType type,
    String color = '#2196F3',
    String icon = 'category',
    int sortOrder = 0,
    int? parentId,
  }) async {
    if (parentId != null) {
      final parent = await getById(parentId);
      if (parent == null) {
        throw ArgumentError('Parent category not found');
      }
      if (parent.type != type.value) {
        throw ArgumentError('Subcategory type must match parent');
      }
      if (parent.parentId != null) {
        throw ArgumentError('Only one level of subcategories is supported');
      }
    }

    return _db.categoriesDao.insertCategory(
      CategoriesCompanion.insert(
        name: name,
        type: type.value,
        color: Value(color),
        icon: Value(icon),
        sortOrder: Value(sortOrder),
        parentId: Value(parentId),
      ),
    );
  }

  Future<bool> updateCategory(Category category, {int? parentId}) async {
    if (parentId != null) {
      if (await _db.categoriesDao.wouldCreateCycle(category.id, parentId)) {
        throw ArgumentError('Cannot set parent: would create a cycle');
      }
      final parent = await getById(parentId);
      if (parent == null) {
        throw ArgumentError('Parent category not found');
      }
      if (parent.type != category.type) {
        throw ArgumentError('Subcategory type must match parent');
      }
      if (parent.parentId != null) {
        throw ArgumentError('Only one level of subcategories is supported');
      }
    }

    return _db.categoriesDao.updateCategory(
      CategoriesCompanion(
        id: Value(category.id),
        name: Value(category.name),
        type: Value(category.type),
        color: Value(category.color),
        icon: Value(category.icon),
        sortOrder: Value(category.sortOrder),
        isArchived: Value(category.isArchived),
        parentId: Value(parentId ?? category.parentId),
      ),
    );
  }

  Future<DeleteCategoryResult> deleteOrArchive(int id) async {
    final descendants = await _db.categoriesDao.getDescendants(id);
    final targets = [if (await getById(id) != null) id, ...descendants.map((c) => c.id)];

    var hasUsage = false;
    for (final targetId in targets) {
      final txnCount = await _db.categoriesDao.countTransactionsForCategory(targetId);
      final budgetCount = await _db.categoriesDao.countBudgetLinesForCategory(targetId);
      if (txnCount > 0 || budgetCount > 0) {
        hasUsage = true;
        break;
      }
    }

    if (hasUsage) {
      for (final targetId in targets) {
        await _db.categoriesDao.archiveCategory(targetId);
      }
      return DeleteCategoryResult.archived;
    }

    for (final targetId in targets.reversed) {
      await _db.categoriesDao.deleteCategory(targetId);
    }
    return DeleteCategoryResult.deleted;
  }

  Future<void> archiveCategory(int id) async {
    final descendants = await _db.categoriesDao.getDescendants(id);
    await _db.categoriesDao.archiveCategory(id);
    for (final child in descendants) {
      await _db.categoriesDao.archiveCategory(child.id);
    }
  }
}

enum DeleteCategoryResult { deleted, archived }
