import 'package:drift/drift.dart';



import '../database/app_database.dart';

import '../database/daos/planned_transactions_dao.dart';

import '../../core/constants.dart';

import '../../domain/planned/planned_occurrence.dart';

import 'transaction_repository.dart';



class PlannedTransactionBoardItem {

  PlannedTransactionBoardItem({

    required this.row,

    required this.displayStage,

    required this.periodKey,

    required this.occurrenceDate,

  });



  final PlannedTransactionRow row;

  final PlannedStage displayStage;

  final String periodKey;

  final DateTime occurrenceDate;

}



class PlannedTransactionRepository {

  PlannedTransactionRepository(this._db);



  final AppDatabase _db;



  Stream<List<PlannedTransactionBoardItem>> watchBoardForMonth(

    int year,

    int month,

  ) {

    return _db.plannedTransactionsDao.watchAllWithDetails().map(

          (rows) => _boardItems(rows, year, month),

        );

  }



  List<PlannedTransactionBoardItem> _boardItems(

    List<PlannedTransactionRow> rows,

    int year,

    int month,

  ) {

    final items = <PlannedTransactionBoardItem>[];

    for (final row in rows) {

      final item = row.item;

      final occurrence = PlannedOccurrence.fromString(item.occurrence);

      final dates = PlannedOccurrenceLogic.occurrenceDatesInMonth(

        occurrence: occurrence,

        startDate: item.startDate,

        endDate: item.endDate,

        year: year,

        month: month,

        weekdaysMask: item.weekdaysMask,

      );

      if (dates.isEmpty) continue;



      for (final occurrenceDate in dates) {

        final periodKey = PlannedOccurrenceLogic.periodKey(

          occurrence: occurrence,

          startDate: item.startDate,

          year: year,

          month: month,

          weekdaysMask: item.weekdaysMask,

          occurrenceDate: occurrenceDate,

        );

        final due = PlannedOccurrenceLogic.isDueInMonth(

          occurrence: occurrence,

          startDate: item.startDate,

          endDate: item.endDate,

          year: year,

          month: month,

          weekdaysMask: item.weekdaysMask,

          occurrenceDate: occurrenceDate,

        );

        final displayStage = PlannedOccurrenceLogic.resolveDisplayStage(

          storedStage: PlannedStage.fromString(item.stage),

          lastCompletedPeriodKey: item.lastCompletedPeriodKey,

          currentPeriodKey: periodKey,

          dueInMonth: due,

        );



        items.add(

          PlannedTransactionBoardItem(

            row: row,

            displayStage: displayStage,

            periodKey: periodKey,

            occurrenceDate: occurrenceDate,

          ),

        );

      }

    }

    return items;

  }



  Future<PlannedTransaction?> getById(int id) =>

      _db.plannedTransactionsDao.getById(id);



  Future<int> create({

    required TransactionType type,

    required int amountCents,

    required int accountId,

    int? categoryId,

    String title = '',

    required PlannedOccurrence occurrence,

    required DateTime startDate,

    DateTime? endDate,

    int weekdaysMask = 0,

    PlannedStage stage = PlannedStage.planned,

  }) {

    final now = DateTime.now();

    return _db.plannedTransactionsDao.insertItem(

      PlannedTransactionsCompanion.insert(

        type: type.value,

        amountCents: amountCents,

        accountId: accountId,

        categoryId: Value(categoryId),

        title: Value(title),

        occurrence: occurrence.value,

        weekdaysMask: Value(weekdaysMask),

        startDate: startDate,

        endDate: Value(endDate),

        stage: Value(stage.value),

        createdAt: Value(now),

        updatedAt: Value(now),

      ),

    );

  }



  Future<void> update({

    required PlannedTransaction existing,

    required TransactionType type,

    required int amountCents,

    required int accountId,

    int? categoryId,

    String title = '',

    required PlannedOccurrence occurrence,

    required DateTime startDate,

    DateTime? endDate,

    int weekdaysMask = 0,

  }) {

    return _db.plannedTransactionsDao.updateItem(

      existing.copyWith(

        type: type.value,

        amountCents: amountCents,

        accountId: accountId,

        categoryId: Value(categoryId),

        title: title,

        occurrence: occurrence.value,

        weekdaysMask: weekdaysMask,

        startDate: startDate,

        endDate: Value(endDate),

        updatedAt: DateTime.now(),

      ),

    );

  }



  Future<void> updateStage(

    int id,

    PlannedStage stage, {

    String? periodKey,

  }) {

    return _db.plannedTransactionsDao.updateStage(

      id,

      stage.value,

      periodKey: periodKey,

    );

  }



  Future<int?> markDoneAndCreateTransaction({

    required PlannedTransactionBoardItem boardItem,

    required TransactionRepository transactionRepo,

  }) async {

    final item = boardItem.row.item;

    final type = TransactionType.fromString(item.type);

    final txnId = await transactionRepo.createTransaction(

      type: type,

      amountCents: item.amountCents,

      date: boardItem.occurrenceDate,

      note: item.title,

      accountId: item.accountId,

      categoryId: item.categoryId,

    );



    await _db.plannedTransactionsDao.updateStage(

      item.id,

      PlannedStage.done.value,

      periodKey: boardItem.periodKey,

    );



    await (_db.update(_db.plannedTransactions)

          ..where((t) => t.id.equals(item.id)))

        .write(

      PlannedTransactionsCompanion(

        linkedTransactionId: Value(txnId),

        updatedAt: Value(DateTime.now()),

      ),

    );



    return txnId;

  }



  Future<void> delete(int id) => _db.plannedTransactionsDao.deleteById(id);

}


