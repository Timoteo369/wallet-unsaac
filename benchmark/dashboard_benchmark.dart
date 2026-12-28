import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:wallet_unsaac/features/dashboard/domain/entities/dashboard_data.dart';
import 'package:wallet_unsaac/features/wallet/domain/entities/wallet_summary.dart';
import 'package:wallet_unsaac/features/wallet/domain/entities/movement.dart';

DashboardData calculate(WalletSummary input) =>
    DashboardCalculator.build(input, today: DateTime(2026, 12, 31));
Object signature(DashboardData d) => [
  d.income,
  d.expenses,
  d.balance,
  d.movementCount,
  for (final c in d.byCategory) [c.category, c.total, c.count],
  for (final m in d.byMonth) [m.year, m.month, m.income, m.expenses],
  for (final day in d.byDay) [day.date, day.balance],
  d.comparison?.currentCents,
  d.comparison?.previousCents,
  d.comparison?.percentage,
];

void main() {
  test('Cálculo directo y compute con entradas deterministas', () async {
    printOnFailure('Revisar equivalencia de las dos series');
    // ignore: avoid_print
    print(
      'Host ${Platform.operatingSystem}, ${Platform.numberOfProcessors} CPU, profile=$kProfileMode debug=$kDebugMode',
    );
    for (final n in [1000, 10000]) {
      final input = WalletSummary(
        movements: [
          for (var i = 0; i < n; i++)
            Movement(
              id: 'mov-$i',
              title: 'Caso $i',
              category: 'Grupo ${i % 17}',
              amount: ((i * 317) % 500000 + 1) / 100,
              type: i % 4 == 0 ? MovementType.income : MovementType.expense,
              date: DateTime(2026, 1, 1 + i % 365),
              deletedAt: i % 47 == 0 ? DateTime(2026, 12, 31) : null,
            ),
        ],
      );
      final baseline = signature(calculate(input));
      final direct = <int>[];
      final isolated = <int>[];
      for (var i = 0; i < 36; i++) {
        for (final useCompute in [i.isEven, !i.isEven]) {
          final timer = Stopwatch()..start();
          final result = useCompute
              ? await compute(calculate, input)
              : calculate(input);
          timer.stop();
          expect(signature(result), equals(baseline));
          if (i >= 5) {
            (useCompute ? isolated : direct).add(timer.elapsedMicroseconds);
          }
        }
      }
      for (final (name, values) in [
        ('directo', direct),
        ('compute', isolated),
      ]) {
        values.sort();
        // ignore: avoid_print
        print(
          'BENCH $n $name us min=${values.first} mediana=${values[15]} p95=${values[29]} max=${values.last}',
        );
      }
      // ignore: avoid_print
      print('Diferencia de medianas en us: ${isolated[15] - direct[15]}');
    }
  }, timeout: const Timeout(Duration(seconds: 300)));
}
