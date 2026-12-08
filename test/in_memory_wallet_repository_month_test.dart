import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:wallet_unsaac/features/wallet/data/repositories/in_memory_wallet_repository.dart';
import 'package:wallet_unsaac/features/wallet/domain/entities/movement.dart';

Movement _movement(String id, DateTime date, {double amount = 10}) => Movement(
  id: id,
  title: id,
  category: 'Prueba',
  amount: amount,
  type: MovementType.income,
  date: date,
);

void main() {
  test('watchMonth filtra límites y ordena por fecha descendente', () async {
    final repository = InMemoryWalletRepository(
      latency: Duration.zero,
      movements: [
        _movement('oct', DateTime.utc(2026, 10, 31, 23, 59)),
        _movement('inicio', DateTime.utc(2026, 11)),
        _movement('dic', DateTime.utc(2026, 12)),
        _movement('fin', DateTime.utc(2026, 11, 30, 23, 59, 59, 999, 999)),
      ],
    );
    addTearDown(repository.dispose);
    final iterator = StreamIterator(
      repository.watchMonth(DateTime.utc(2026, 11, 15)),
    );
    addTearDown(iterator.cancel);
    expect(await iterator.moveNext(), isTrue);
    expect(iterator.current.movements.map((m) => m.id), ['fin', 'inicio']);
    expect(iterator.current.balance, 20);

    await repository.addMovement(
      _movement('otro-mes', DateTime.utc(2026, 12, 2)),
    );
    await repository.addMovement(
      _movement('medio', DateTime.utc(2026, 11, 15)),
    );
    expect(await iterator.moveNext(), isTrue);
    expect(iterator.current.movements.map((m) => m.id), [
      'fin',
      'medio',
      'inicio',
    ]);
    expect(iterator.current.balance, 30);
  });

  test(
    'watchMonth refleja edición que mueve un movimiento fuera del mes',
    () async {
      final repository = InMemoryWalletRepository(
        latency: Duration.zero,
        movements: [_movement('mov', DateTime.utc(2026, 11, 5))],
      );
      addTearDown(repository.dispose);
      final iterator = StreamIterator(
        repository.watchMonth(DateTime.utc(2026, 11)),
      );
      addTearDown(iterator.cancel);
      expect(await iterator.moveNext(), isTrue);
      expect(iterator.current.movements.single.id, 'mov');
      await repository.updateMovement(_movement('mov', DateTime.utc(2026, 12)));
      expect(await iterator.moveNext(), isTrue);
      expect(iterator.current.movements, isEmpty);
      expect(iterator.current.balance, 0);
    },
  );

  test(
    'watchMonth excluye borrados lógicos y conserva el ID archivado',
    () async {
      final repository = InMemoryWalletRepository(
        latency: Duration.zero,
        movements: [_movement('nov', DateTime.utc(2026, 11, 5), amount: 13.37)],
      );
      addTearDown(repository.dispose);
      final iterator = StreamIterator(
        repository.watchMonth(DateTime.utc(2026, 11)),
      );
      addTearDown(iterator.cancel);
      expect(await iterator.moveNext(), isTrue);
      expect(iterator.current.balance, 13.37);

      await repository.softDelete('nov');
      expect(await iterator.moveNext(), isTrue);
      expect(iterator.current.movements, isEmpty);
      expect(iterator.current.balance, 0);
      expect(repository.archivedMovements.single.id, 'nov');
    },
  );
}
