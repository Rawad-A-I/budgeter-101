import 'package:drift/drift.dart';

import '../database/app_database.dart';
import '../../core/currency_converter.dart';

class ExchangeRateRepository {
  ExchangeRateRepository(this._db);

  final AppDatabase _db;

  Future<List<ExchangeRate>> getAll() => _db.exchangeRatesDao.getAll();

  Stream<List<ExchangeRate>> watchAll() => _db.exchangeRatesDao.watchAll();

  Future<int> upsertRate({
    int? id,
    required String fromCode,
    required String toCode,
    required double rate,
    required DateTime effectiveDate,
  }) {
    final from = fromCode.toUpperCase();
    final to = toCode.toUpperCase();
    if (from == to) {
      throw ArgumentError('From and to currency must differ');
    }
    if (rate <= 0) throw ArgumentError('Rate must be positive');

    if (id == null) {
      return _db.exchangeRatesDao.insertRate(
        ExchangeRatesCompanion.insert(
          fromCurrencyCode: from,
          toCurrencyCode: to,
          rate: rate,
          effectiveDate: effectiveDate,
        ),
      );
    }
    return _db.exchangeRatesDao
        .updateRate(
          ExchangeRatesCompanion(
            id: Value(id),
            fromCurrencyCode: Value(from),
            toCurrencyCode: Value(to),
            rate: Value(rate),
            effectiveDate: Value(effectiveDate),
          ),
        )
        .then((_) => id);
  }

  Future<void> deleteRate(int id) => _db.exchangeRatesDao.deleteRate(id);

  Future<CurrencyConverter> buildConverter(String baseCurrencyCode) async {
    final rates = await getAll();
    return CurrencyConverter(
      baseCurrencyCode: baseCurrencyCode,
      rates: rates
          .map(
            (r) => ExchangeRateQuote(
              fromCode: r.fromCurrencyCode,
              toCode: r.toCurrencyCode,
              rate: r.rate,
              effectiveDate: r.effectiveDate,
            ),
          )
          .toList(),
    );
  }
}
