import 'currency.dart';

/// One stored exchange rate: 1 [fromCode] = [rate] [toCode].
class ExchangeRateQuote {
  const ExchangeRateQuote({
    required this.fromCode,
    required this.toCode,
    required this.rate,
    required this.effectiveDate,
  });

  final String fromCode;
  final String toCode;
  final double rate;
  final DateTime effectiveDate;
}

class CurrencyConverter {
  CurrencyConverter({
    required this.baseCurrencyCode,
    required List<ExchangeRateQuote> rates,
  }) : _rates = List.unmodifiable(rates);

  final String baseCurrencyCode;
  final List<ExchangeRateQuote> _rates;

  int convert({
    required int amountCents,
    required String fromCode,
    required String toCode,
    DateTime? asOf,
  }) {
    final from = fromCode.toUpperCase();
    final to = toCode.toUpperCase();
    if (from == to) return amountCents;

    final fromInfo = Currencies.find(from);
    final toInfo = Currencies.find(to);
    final fromMajor = amountCents / fromInfo.minorUnitFactor;
    final crossRate = rateBetween(from, to, asOf: asOf);
    if (crossRate == null) return amountCents;
    final toMajor = fromMajor * crossRate;
    return (toMajor * toInfo.minorUnitFactor).round();
  }

  double? rateBetween(String from, String to, {DateTime? asOf}) {
    final f = from.toUpperCase();
    final t = to.toUpperCase();
    if (f == t) return 1.0;

    final direct = _lookup(f, t, asOf: asOf);
    if (direct != null) return direct;

    final inverse = _lookup(t, f, asOf: asOf);
    if (inverse != null && inverse != 0) return 1 / inverse;

    final base = baseCurrencyCode.toUpperCase();
    if (f != base && t != base) {
      final toBase = rateBetween(f, base, asOf: asOf);
      final fromBase = rateBetween(base, t, asOf: asOf);
      if (toBase != null && fromBase != null) return toBase * fromBase;
    }
    return null;
  }

  double? _lookup(String from, String to, {DateTime? asOf}) {
    final candidates = _rates
        .where((r) => r.fromCode == from && r.toCode == to)
        .where((r) => asOf == null || !r.effectiveDate.isAfter(asOf))
        .toList()
      ..sort((a, b) => b.effectiveDate.compareTo(a.effectiveDate));
    return candidates.isEmpty ? null : candidates.first.rate;
  }
}
