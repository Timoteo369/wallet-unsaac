import 'package:flutter_test/flutter_test.dart';
import 'package:wallet_unsaac/features/dashboard/domain/entities/dashboard_data.dart';
import 'package:wallet_unsaac/features/wallet/domain/entities/movement.dart';
import 'package:wallet_unsaac/features/wallet/domain/entities/wallet_summary.dart';

Movement _entry(
  String category,
  double amount,
  DateTime date, {
  bool income = false,
  bool deleted = false,
}) => Movement(
  id: '$category-$amount',
  title: 'Movimiento',
  category: category,
  amount: amount,
  type: income ? MovementType.income : MovementType.expense,
  date: date,
  deletedAt: deleted ? date : null,
);

void main() {
  final sample = WalletSummary(
    movements: [
      _entry('Casa', 25.50, DateTime(2026, 3, 30, 23, 59, 59, 999, 999)),
      _entry('Trabajo', 100, DateTime(2025, 12, 31), income: true),
      _entry('Casa', 10.10, DateTime(2026, 1, 1)),
      _entry('Otro', 5, DateTime(2026, 3, 15), income: true),
    ],
  );
  test('Indicadores y conteo usan importes positivos y saldo firmado', () {
    final data = DashboardCalculator.build(sample);
    expect(data.income, 105);
    expect(data.expenses, 35.6);
    expect(data.balance, 69.4);
    expect(data.movementCount, 4);
  });
  test('Agrupa categorías, suma ambos tipos y ordena por volumen', () {
    final data = DashboardCalculator.build(sample);
    expect(data.byCategory.map((c) => c.category), ['Trabajo', 'Casa', 'Otro']);
    expect(data.byCategory[1].total, 35.6);
    expect(data.byCategory[1].count, 2);
    expect(
      data.byCategory.first.percentageOf(data.income + data.expenses),
      closeTo(71.12, 0.01),
    );
  });
  test('Cada grupo mensual tiene ingresos y egresos en orden cronológico', () {
    final data = DashboardCalculator.build(sample);
    expect(data.byMonth.map((m) => (m.year, m.month, m.income, m.expenses)), [
      (2025, 12, 100.0, 0.0),
      (2026, 1, 0.0, 10.10),
      (2026, 3, 5.0, 25.50),
    ]);
  });
  test('No mezcla meses homónimos de años distintos', () {
    final items = WalletSummary(
      movements: [
        _entry('A', 4, DateTime(2026, 2)),
        _entry('A', 8, DateTime(2024, 2)),
      ],
    );
    expect(DashboardCalculator.build(items).byMonth.map((m) => m.label), [
      'feb 2024',
      'feb 2026',
    ]);
  });
  test('El filtro de tipo se aplica antes de ambas series', () {
    final data = DashboardCalculator.build(
      sample,
      filter: const DashboardFilter(type: MovementType.expense),
    );
    expect(data.income, 0);
    expect(data.balance, -35.6);
    expect(data.byCategory.single.category, 'Casa');
    expect(data.byMonth.every((m) => m.income == 0), isTrue);
  });
  test('Combina rango y tipo sin alterar el resumen', () {
    final data = DashboardCalculator.build(
      sample,
      filter: DashboardFilter(
        type: MovementType.income,
        from: DateTime(2026),
        to: DateTime(2026, 3, 30),
      ),
    );
    expect(data.movementCount, 1);
    expect(data.balance, 5);
    expect(sample.movements, hasLength(4));
  });
  test(
    'Incluye medianoche inicial y último microsegundo, excluye el día siguiente',
    () {
      final day = DateTime(2026, 3, 30);
      final items = WalletSummary(
        movements: [
          ...sample.movements,
          _entry('Inicio', 1, day),
          _entry('Fuera', 20, DateTime(2026, 3, 31)),
        ],
      );
      final data = DashboardCalculator.build(
        items,
        filter: DashboardFilter(from: day, to: day),
      );
      expect(data.movementCount, 2);
      expect(data.expenses, 26.5);
    },
  );
  test('Un resumen vacío conserva ceros y series vacías', () {
    final data = DashboardCalculator.build(const WalletSummary(movements: []));
    expect(data.isEmpty, isTrue);
    expect(
      [data.balance, data.income, data.expenses, data.movementCount],
      [0, 0, 0, 0],
    );
    expect(data.byMonth, isEmpty);
    expect(data.byCategory, isEmpty);
  });
  test('La papelera se excluye de todos los cálculos', () {
    final items = WalletSummary(
      movements: [
        ...sample.movements,
        _entry('Eliminado', 99, DateTime(2023), deleted: true),
      ],
    );
    final data = DashboardCalculator.build(items);
    expect(data.movementCount, 4);
    expect(data.income, 105);
    expect(data.expenses, 35.6);
    expect(data.byMonth, hasLength(3));
    expect(data.byCategory, hasLength(3));
  });
  test('Otros preserva los importes y el desglose completo', () {
    final items = WalletSummary(
      movements: [
        for (var n = 1; n <= 12; n++)
          _entry('Grupo $n', n.toDouble(), DateTime(2026)),
      ],
    );
    final data = DashboardCalculator.build(items);
    expect(data.sectors, hasLength(6));
    expect(
      data.sectors.fold<double>(0, (sum, item) => sum + item.total),
      data.expenses,
    );
    expect(data.sectors.fold<int>(0, (sum, item) => sum + item.count), 12);
    expect(data.byCategory, hasLength(12));
  });

  group('Saldo diario del conjunto filtrado', () {
    final ledger = WalletSummary(
      movements: [
        _entry(
          'Fin',
          15.25,
          DateTime(2026, 1, 3, 23, 59, 59, 999, 999),
          income: true,
        ),
        _entry('Inicio', 100, DateTime(2025, 12, 31, 12), income: true),
        _entry('Pago', 120, DateTime(2026, 1, 1, 20)),
        _entry('Extra', 5, DateTime(2026, 1, 1, 8), income: true),
        _entry('Eliminado', 500, DateTime(2026, 1, 2), deleted: true),
      ],
    );
    test(
      'Ordena días, compensa tipos el mismo día y admite cierres negativos',
      () {
        final data = DashboardCalculator.build(ledger);
        expect(data.byDay.map((point) => point.date), [
          DateTime(2025, 12, 31),
          DateTime(2026),
          DateTime(2026, 1, 3),
        ]);
        expect(data.byDay.map((point) => point.balance), [100, -15, 0.25]);
        expect(data.byDay.last.balance, data.balance);
      },
    );
    test('Ingreso y egreso que se compensan dejan un punto válido en cero', () {
      final date = DateTime(2026, 2, 3);
      final data = DashboardCalculator.build(
        WalletSummary(
          movements: [
            _entry('A', 0.1, date, income: true),
            _entry('B', 0.2, date, income: true),
            _entry('C', 0.3, date),
          ],
        ),
      );
      expect(data.byDay.single.balance, 0);
      expect(data.isEmpty, isFalse);
    });
    test('Ingresos y egresos inician en cero de manera independiente', () {
      for (final (type, values) in [
        (MovementType.income, [100, 105, 120.25]),
        (MovementType.expense, [-120]),
      ]) {
        final data = DashboardCalculator.build(
          ledger,
          filter: DashboardFilter(type: type),
        );
        expect(data.byDay.map((point) => point.balance), values);
      }
    });
    test(
      'El período descarta el saldo previo e incluye todo el último día',
      () {
        final data = DashboardCalculator.build(
          ledger,
          filter: DashboardFilter(
            from: DateTime(2026),
            to: DateTime(2026, 1, 3),
          ),
        );
        expect(data.byDay.map((point) => point.balance), [-115, -99.75]);
      },
    );
    test('La papelera no crea puntos ni modifica el acumulado', () {
      final data = DashboardCalculator.build(
        ledger,
        filter: DashboardFilter(from: DateTime(2026, 1, 2)),
      );
      expect(data.byDay.single.date, DateTime(2026, 1, 3));
      expect(data.byDay.single.balance, 15.25);
    });
    test('El período sin actividad no produce un punto ficticio en cero', () {
      final data = DashboardCalculator.build(
        ledger,
        filter: DashboardFilter(to: DateTime(2024)),
      );
      expect(data.byDay, isEmpty);
      expect(data.balance, 0);
    });
    test(
      'Un filtro combinado mantiene el último cierre y el indicador iguales',
      () {
        final data = DashboardCalculator.build(
          ledger,
          filter: DashboardFilter(
            type: MovementType.income,
            from: DateTime(2026),
            to: DateTime(2026, 1, 1),
          ),
        );
        expect(data.byDay.single.balance, 5);
        expect(data.byDay.single.balance, data.balance);
      },
    );
  });

  for (final (before, now, expected) in [
    (100, 120, 20.0),
    (100, 70, -30.0),
    (100, 100, 0.0),
    (100, 0, -100.0),
    (0, 30, null),
    (0, 0, 0.0),
  ]) {
    test('Variación de egresos de $before a $now con cambio de año', () {
      final summary = WalletSummary(
        movements: [
          if (before > 0)
            _entry('Mes previo', before.toDouble(), DateTime(2025, 12, 31)),
          if (now > 0)
            _entry('Mes actual', now.toDouble(), DateTime(2026, 1, 3)),
          _entry('Ingreso', 50, DateTime(2026), income: true),
          _entry('Papelera', 99, DateTime(2025, 12), deleted: true),
          _entry('Después', 100, DateTime(2026, 1, 6)),
        ],
      );
      final data = DashboardCalculator.build(
        summary,
        filter: DashboardFilter(from: DateTime(2026), to: DateTime(2026, 1, 5)),
      );
      expect(data.comparison!.percentage, expected);
      expect(data.expenses, now);
      expect(data.comparison!.previousMonth, DateTime(2025, 12));
    });
  }
  test('El filtro de ingresos omite la comparación', () {
    expect(
      DashboardCalculator.build(
        sample,
        filter: const DashboardFilter(type: MovementType.income),
      ).comparison,
      isNull,
    );
  });
}
