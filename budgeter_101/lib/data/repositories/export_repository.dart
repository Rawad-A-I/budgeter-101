import 'dart:convert';
import 'dart:io';

import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';

import '../database/app_database.dart';

class ExportRepository {
  ExportRepository(this._db);

  final AppDatabase _db;

  Future<void> exportJson() async {
    final data = await _buildJson();
    final dir = await getTemporaryDirectory();
    final file = File('${dir.path}/budgeter_101_export.json');
    await file.writeAsString(const JsonEncoder.withIndent('  ').convert(data));
    await Share.shareXFiles([XFile(file.path)], text: 'Budgeter 101 export');
  }

  Future<void> exportCsv() async {
    final csv = await _buildCsv();
    final dir = await getTemporaryDirectory();
    final file = File('${dir.path}/budgeter_101_transactions.csv');
    await file.writeAsString(csv);
    await Share.shareXFiles([XFile(file.path)], text: 'Budgeter 101 transactions');
  }

  Future<Map<String, dynamic>> _buildJson() async {
    final accounts = await _db.select(_db.accounts).get();
    final categories = await _db.select(_db.categories).get();
    final transactions = await _db.select(_db.transactions).get();
    final periods = await _db.select(_db.budgetPeriods).get();
    final lines = await _db.select(_db.budgetLines).get();
    final adjustments = await _db.select(_db.envelopeAdjustments).get();
    final settings = await _db.select(_db.appSettings).get();

    return {
      'version': 1,
      'exportedAt': DateTime.now().toIso8601String(),
      'accounts': accounts.map(_accountToJson).toList(),
      'categories': categories.map(_categoryToJson).toList(),
      'transactions': transactions.map(_transactionToJson).toList(),
      'budget_periods': periods.map(_periodToJson).toList(),
      'budget_lines': lines.map(_lineToJson).toList(),
      'envelope_adjustments': adjustments.map(_adjToJson).toList(),
      'settings':
          settings.map((s) => {'key': s.key, 'value': s.value}).toList(),
    };
  }

  Future<String> _buildCsv() async {
    final transactions = await _db.select(_db.transactions).get();
    final accounts = {
      for (final a in await _db.select(_db.accounts).get()) a.id: a.name,
    };
    final categories = {
      for (final c in await _db.select(_db.categories).get()) c.id: c.name,
    };

    final buffer = StringBuffer(
      'id,type,amount_cents,date,note,account,category,from_account,to_account\n',
    );
    for (final t in transactions) {
      buffer.writeln([
        t.id,
        t.type,
        t.amountCents,
        t.date.toIso8601String(),
        _escapeCsv(t.note),
        t.accountId != null ? accounts[t.accountId] ?? '' : '',
        t.categoryId != null ? categories[t.categoryId] ?? '' : '',
        t.fromAccountId != null ? accounts[t.fromAccountId] ?? '' : '',
        t.toAccountId != null ? accounts[t.toAccountId] ?? '' : '',
      ].join(','));
    }
    return buffer.toString();
  }

  String _escapeCsv(String value) {
    if (value.contains(',') || value.contains('"') || value.contains('\n')) {
      return '"${value.replaceAll('"', '""')}"';
    }
    return value;
  }

  Map<String, dynamic> _accountToJson(Account a) => {
        'id': a.id,
        'name': a.name,
        'type': a.type,
        'opening_balance_cents': a.openingBalanceCents,
        'currency_code': a.currencyCode,
        'color': a.color,
        'icon': a.icon,
        'is_archived': a.isArchived,
        'created_at': a.createdAt.toIso8601String(),
      };

  Map<String, dynamic> _categoryToJson(Category c) => {
        'id': c.id,
        'name': c.name,
        'type': c.type,
        'color': c.color,
        'icon': c.icon,
        'sort_order': c.sortOrder,
        'is_archived': c.isArchived,
      };

  Map<String, dynamic> _transactionToJson(Transaction t) => {
        'id': t.id,
        'type': t.type,
        'amount_cents': t.amountCents,
        'date': t.date.toIso8601String(),
        'note': t.note,
        'account_id': t.accountId,
        'category_id': t.categoryId,
        'from_account_id': t.fromAccountId,
        'to_account_id': t.toAccountId,
        'created_at': t.createdAt.toIso8601String(),
        'updated_at': t.updatedAt.toIso8601String(),
      };

  Map<String, dynamic> _periodToJson(BudgetPeriod p) => {
        'id': p.id,
        'year': p.year,
        'month': p.month,
        'created_at': p.createdAt.toIso8601String(),
      };

  Map<String, dynamic> _lineToJson(BudgetLine l) => {
        'id': l.id,
        'budget_period_id': l.budgetPeriodId,
        'category_id': l.categoryId,
        'monthly_limit_cents': l.monthlyLimitCents,
        'envelope_allocated_cents': l.envelopeAllocatedCents,
        'is_envelope_mode': l.isEnvelopeMode,
      };

  Map<String, dynamic> _adjToJson(EnvelopeAdjustment a) => {
        'id': a.id,
        'budget_period_id': a.budgetPeriodId,
        'from_category_id': a.fromCategoryId,
        'to_category_id': a.toCategoryId,
        'amount_cents': a.amountCents,
        'note': a.note,
        'created_at': a.createdAt.toIso8601String(),
      };
}
