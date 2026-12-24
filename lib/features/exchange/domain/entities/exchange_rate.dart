final class ExchangeRate {
  const ExchangeRate({
    required this.base,
    required this.quote,
    required this.rate,
    required this.date,
  });
  final String base;
  final String quote;
  final double rate;
  // Fecha civil de referencia del proveedor, sin conversión a hora local.
  final DateTime date;
}
