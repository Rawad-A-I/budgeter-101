import 'package:drift/drift.dart';
import '../app_database.dart';
import '../tables/exchange_rates.dart';

part 'exchange_rates_dao.g.dart';

@DriftAccessor(tables: [ExchangeRates])
class ExchangeRatesDao extends DatabaseAccessor<AppDatabase>
    with _$ExchangeRatesDaoMixin {
  ExchangeRatesDao(super.db);

  Future<List<ExchangeRate>> getAll() =>
      (select(exchangeRates)
            ..orderBy([
              (r) => OrderingTerm.desc(r.effectiveDate),
              (r) => OrderingTerm.asc(r.fromCurrencyCode),
            ]))
          .get();

  Stream<List<ExchangeRate>> watchAll() =>
      (select(exchangeRates)
            ..orderBy([
              (r) => OrderingTerm.desc(r.effectiveDate),
              (r) => OrderingTerm.asc(r.fromCurrencyCode),
            ]))
          .watch();

  Future<int> insertRate(ExchangeRatesCompanion entry) =>
      into(exchangeRates).insert(entry);

  Future<bool> updateRate(ExchangeRatesCompanion entry) =>
      update(exchangeRates).replace(entry);

  Future<int> deleteRate(int id) =>
      (delete(exchangeRates)..where((r) => r.id.equals(id))).go();
}
