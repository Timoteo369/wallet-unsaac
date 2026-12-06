import 'package:flutter_test/flutter_test.dart';

import 'package:wallet_unsaac/features/wallet/domain/entities/movement.dart';
import 'package:wallet_unsaac/features/wallet/domain/entities/wallet_summary.dart';
import 'package:wallet_unsaac/features/wallet/presentation/blocs/movements/movements_state.dart';

void main() {
  // =====================================================
  // DATOS DE PRUEBA
  // =====================================================

  // Primer ingreso.
  final sueldo = Movement(
    id: 'mov_001',
    title: 'Sueldo',
    category: 'Trabajo',
    amount: 100.00,
    type: MovementType.income,
    date: DateTime(2026, 12, 5),
  );

  // Primer egreso.
  final pasajes = Movement(
    id: 'mov_002',
    title: 'Pasajes',
    category: 'Transporte',
    amount: 40.00,
    type: MovementType.expense,
    date: DateTime(2026, 12, 5),
  );

  // Segundo ingreso.
  final ingresoExtra = Movement(
    id: 'mov_003',
    title: 'Ingreso extra',
    category: 'Otros',
    amount: 30.00,
    type: MovementType.income,
    date: DateTime(2026, 12, 5),
  );

  // Segundo egreso.
  final alimentacion = Movement(
    id: 'mov_004',
    title: 'Alimentación',
    category: 'Comida',
    amount: 10.00,
    type: MovementType.expense,
    date: DateTime(2026, 12, 5),
  );

  // Resumen financiero completo.
  //
  // Ingresos: 100 + 30 = 130
  // Egresos:   40 + 10 = 50
  // Saldo:    130 - 50 = 80
  final summary = WalletSummary(
    movements: [sueldo, pasajes, ingresoExtra, alimentacion],
  );

  group('Reto 4 - Filtros de MovementsReady', () {
    // =====================================================
    // PRUEBA 1: FILTRO TODOS
    // =====================================================

    test('Muestra todos los movimientos por defecto', () {
      final state = MovementsReady(summary);

      // El filtro inicial debe ser "Todos".
      expect(state.filter, MovementFilter.all);

      // Debe mostrar los cuatro movimientos originales.
      expect(state.visibleMovements.length, 4);

      expect(state.visibleMovements, orderedEquals(summary.movements));

      // Los cálculos financieros permanecen intactos.
      expect(state.summary.income, 130.00);
      expect(state.summary.expenses, 50.00);
      expect(state.summary.balance, 80.00);
    });

    // =====================================================
    // PRUEBA 2: FILTRO INGRESOS
    // =====================================================

    test('Muestra únicamente los ingresos', () {
      final state = MovementsReady(summary, filter: MovementFilter.income);

      // Solo deben aparecer los dos ingresos.
      expect(state.visibleMovements.length, 2);

      expect(state.visibleMovements, orderedEquals([sueldo, ingresoExtra]));

      // Todos los movimientos visibles son ingresos.
      expect(
        state.visibleMovements.every((movement) => movement.isIncome),
        isTrue,
      );

      // El filtro no modifica el saldo total.
      expect(state.summary.balance, 80.00);
      expect(state.summary.movements.length, 4);
    });

    // =====================================================
    // PRUEBA 3: FILTRO EGRESOS
    // =====================================================

    test('Muestra únicamente los egresos', () {
      final state = MovementsReady(summary, filter: MovementFilter.expense);

      // Solo deben aparecer los dos egresos.
      expect(state.visibleMovements.length, 2);

      expect(state.visibleMovements, orderedEquals([pasajes, alimentacion]));

      // Ningún movimiento visible debe ser un ingreso.
      expect(
        state.visibleMovements.every((movement) => !movement.isIncome),
        isTrue,
      );

      // El resumen conserva todos los movimientos.
      expect(state.summary.movements.length, 4);

      // El saldo total no debe cambiar.
      expect(state.summary.balance, 80.00);
    });

    // =====================================================
    // PRUEBA 4: COPYWITH E INMUTABILIDAD
    // =====================================================

    test('copyWith cambia el filtro sin alterar el estado original', () {
      final original = MovementsReady(summary, isSaving: true);

      // Seleccionar el filtro de egresos.
      final filtered = original.copyWith(filter: MovementFilter.expense);

      // El estado original conserva su filtro.
      expect(original.filter, MovementFilter.all);

      // El nuevo estado utiliza el filtro solicitado.
      expect(filtered.filter, MovementFilter.expense);

      // Se conserva el indicador del Reto 2.
      expect(filtered.isSaving, isTrue);

      // Se mantiene el mismo resumen financiero.
      expect(filtered.summary, same(summary));

      // Ambos estados son diferentes para Equatable.
      expect(filtered, isNot(equals(original)));

      // Una copia sin modificaciones es equivalente.
      expect(filtered.copyWith(), equals(filtered));

      // El saldo no cambia en ninguno de los estados.
      expect(original.summary.balance, 80.00);
      expect(filtered.summary.balance, 80.00);
    });
  });
}
