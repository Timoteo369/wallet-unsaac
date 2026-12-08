/// Intervalo de un mes calendario: inicio inclusivo y mes siguiente exclusivo.
///
/// Conserva la zona local o UTC del valor recibido para evitar mezclar límites.
final class MonthRange {
  MonthRange.forMonth(DateTime month)
    : start = month.isUtc
          ? DateTime.utc(month.year, month.month)
          : DateTime(month.year, month.month),
      endExclusive = month.isUtc
          ? DateTime.utc(month.year, month.month + 1)
          : DateTime(month.year, month.month + 1);

  final DateTime start;
  final DateTime endExclusive;

  bool contains(DateTime date) =>
      !date.isBefore(start) && date.isBefore(endExclusive);
}
