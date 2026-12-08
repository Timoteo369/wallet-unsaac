import 'package:flutter_test/flutter_test.dart';
import 'package:wallet_unsaac/features/wallet/data/repositories/in_memory_wallet_repository.dart';
import 'package:wallet_unsaac/features/wallet/domain/entities/movement.dart';

void main() {
  test(
    'el repositorio en memoria entrega los movimientos de demostración',
    () async {
      final repository = InMemoryWalletRepository(latency: Duration.zero);

      final summary = await repository.loadSummary();

      expect(summary.movements, hasLength(7));
      expect(summary.income, 1770);
      expect(summary.expenses, 495.40);
      expect(summary.balance, closeTo(1274.60, 0.001));
    },
  );

  test(
    'softDelete oculta el movimiento y mantiene su ID en la papelera',
    () async {
      final movement = Movement(
        id: 'tx-1',
        title: 'Ingreso',
        category: 'Prueba',
        amount: 100,
        type: MovementType.income,
        date: DateTime(2026, 12, 1),
      );
      final repository = InMemoryWalletRepository(
        latency: Duration.zero,
        movements: [movement],
      );
      addTearDown(repository.dispose);
      expect((await repository.loadSummary()).balance, 100);

      final summary = await repository.softDelete('tx-1');
      expect(summary.movements, isEmpty);
      expect(summary.balance, 0);
      expect(repository.archivedMovements.single.id, 'tx-1');
      expect(repository.archivedMovements.single.deletedAt, isNotNull);
      final firstDate = repository.archivedMovements.single.deletedAt;
      await repository.softDelete('tx-1');
      expect(repository.archivedMovements.single.deletedAt, firstDate);
    },
  );

  test(
    'eliminar y vaciar historial conservan documentos en la papelera',
    () async {
      final movements = [
        Movement(
          id: 'a',
          title: 'Ingreso',
          category: 'Prueba',
          amount: 50,
          type: MovementType.income,
          date: DateTime(2026, 12, 1),
        ),
        Movement(
          id: 'b',
          title: 'Egreso',
          category: 'Prueba',
          amount: 10,
          type: MovementType.expense,
          date: DateTime(2026, 12, 2),
        ),
      ];
      final repository = InMemoryWalletRepository(
        latency: Duration.zero,
        movements: movements,
      );
      addTearDown(repository.dispose);
      final afterRemove = await repository.removeMovement('a');
      expect(afterRemove.movements.map((movement) => movement.id), ['b']);
      expect(afterRemove.balance, -10);
      final afterClear = await repository.clearMovements();
      expect(afterClear.isEmpty, isTrue);
      expect(afterClear.balance, 0);
      expect(repository.archivedMovements.map((movement) => movement.id), [
        'a',
        'b',
      ]);
    },
  );
}
