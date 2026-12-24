import '../domain/entities/exchange_rate.dart';
import '../domain/failures/exchange_exception.dart';

abstract final class FrankfurterMapper {
  static ExchangeRate fromJson(Object? json) {
    if (json case {
      'base': 'USD',
      'quote': 'PEN',
      'date': String date,
      'rate': num rate,
    }) {
      final parsed = DateTime.tryParse(date);
      if (parsed != null &&
          date.length == 10 &&
          parsed.toIso8601String().substring(0, 10) == date &&
          rate.isFinite &&
          rate > 0) {
        return ExchangeRate(
          base: 'USD',
          quote: 'PEN',
          rate: rate.toDouble(),
          date: parsed,
        );
      }
    }
    throw const ExchangeException(ExchangeFailureReason.invalid);
  }
}
