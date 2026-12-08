import 'package:flutter_test/flutter_test.dart';
import 'package:wallet_unsaac/features/wallet/domain/entities/month_range.dart';

void main() {
  test('rango UTC incluye el inicio y excluye el siguiente mes', () {
    final range = MonthRange.forMonth(DateTime.utc(2026, 11, 18, 12));
    expect(range.start, DateTime.utc(2026, 11));
    expect(range.endExclusive, DateTime.utc(2026, 12));
    expect(range.contains(DateTime.utc(2026, 11)), isTrue);
    expect(
      range.contains(DateTime.utc(2026, 11, 30, 23, 59, 59, 999, 999)),
      isTrue,
    );
    expect(range.contains(DateTime.utc(2026, 12)), isFalse);
    expect(range.contains(DateTime.utc(2026, 10, 31, 23, 59, 59)), isFalse);
  });

  test('diciembre cruza al año siguiente y conserva zona local', () {
    final range = MonthRange.forMonth(DateTime(2026, 12, 15));
    expect(range.start, DateTime(2026, 12));
    expect(range.endExclusive, DateTime(2027));
    expect(range.start.isUtc, isFalse);
    expect(range.endExclusive.isUtc, isFalse);
    expect(range.contains(DateTime(2027)), isFalse);
  });
}
