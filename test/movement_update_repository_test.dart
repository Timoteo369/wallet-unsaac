import 'package:flutter_test/flutter_test.dart';

import 'package:wallet_unsaac/features/wallet/domain/entities/movement.dart';
import 'package:wallet_unsaac/features/wallet/data/repositories/in_memory_wallet_repository.dart';

void main() {
  // Movimientos controlados para las pruebas.
  final ingreso = Movement(
    id: 'mov_001',
    title: 'Sueldo',
    category: 'Trabajo',
    amount: 100.00,
    type: MovementType.income,
    date: DateTime(2026, 12, 5),
  );

  final egreso = Movement(
    id: 'mov_002',
    title: 'Almuerzo',
    category: 'Alimentación',
    amount: 25.50,
    type: MovementType.expense,
    date: DateTime(2026, 12, 5),
  );

  group('InMemoryWalletRepository - actualización', () {
    // PRUEBA 1: ACTUALIZAR UN MOVIMIENTO EXISTENTE.
    test('Conserva ID y posición, y recalcula el saldo', () async {
      final repository = InMemoryWalletRepository(
        movements: [ingreso, egreso],
        latency: Duration.zero,
      );

      // Consultar el resumen antes de editar.
      final antes = await repository.loadSummary();

      // Crear una versión corregida del egreso.
      final corregido = egreso.copyWith(
        title: 'Almuerzo corregido',
        amount: 15.50,
      );

      // Actualizar el movimiento en el repositorio real.
      final despues = await repository.updateMovement(corregido);

      // La cantidad de movimientos debe mantenerse.
      expect(despues.movements.length, 2);

      // El primer movimiento no debe cambiar de posición.
      expect(despues.movements[0], ingreso);

      // El movimiento corregido debe permanecer en la posición 1.
      expect(despues.movements[1].id, 'mov_002');
      expect(despues.movements[1].title, 'Almuerzo corregido');
      expect(despues.movements[1].amount, 15.50);

      // Verificar el cálculo del saldo.
      expect(antes.balance, 74.50);
      expect(despues.balance, 84.50);

      // El resumen anterior debe permanecer sin modificaciones.
      expect(antes.movements[1].amount, 25.50);

      // Comprobar que los cambios permanecen en el repositorio.
      final recargado = await repository.loadSummary();
      expect(recargado, despues);
    });

    // PRUEBA 2: INTENTAR EDITAR UN ID INEXISTENTE.
    test('No modifica el historial si el ID no existe', () async {
      final repository = InMemoryWalletRepository(
        movements: [ingreso, egreso],
        latency: Duration.zero,
      );

      final inexistente = Movement(
        id: 'mov_999',
        title: 'Movimiento inexistente',
        category: 'Otros',
        amount: 500.00,
        type: MovementType.expense,
        date: DateTime(2026, 12, 5),
      );

      // El repositorio debe informar el error.
      await expectLater(
        repository.updateMovement(inexistente),
        throwsException,
      );

      // El historial original no debe cambiar.
      final resumen = await repository.loadSummary();

      expect(resumen.movements.length, 2);
      expect(resumen.movements[0], ingreso);
      expect(resumen.movements[1], egreso);
      expect(resumen.balance, 74.50);
    });
  });
}
