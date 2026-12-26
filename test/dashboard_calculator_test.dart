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
}
