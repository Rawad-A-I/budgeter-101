import 'package:drift/drift.dart';

class ExchangeRates extends Table {
  IntColumn get id => integer().autoIncrement()();
  TextColumn get fromCurrencyCode => text().withLength(min: 3, max: 3)();
  TextColumn get toCurrencyCode => text().withLength(min: 3, max: 3)();
  RealColumn get rate => real()();
  DateTimeColumn get effectiveDate => dateTime()();
  DateTimeColumn get createdAt => dateTime().withDefault(currentDateAndTime)();
}
