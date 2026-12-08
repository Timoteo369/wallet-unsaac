import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:wallet_unsaac/features/wallet/data/repositories/in_memory_wallet_repository.dart';
import 'package:wallet_unsaac/features/wallet/domain/entities/movement.dart';

void main() {
  test(
    'eliminar y restaurar conserva ID, auditoría y saldo reactivo',
    () async {
      final createdAt = DateTime.utc(2026, 12, 1);
      final original = Movement(
        id: 'tx-trash',
        title: 'Beca',
        category: 'Estudio',
        amount: 20,
        type: MovementType.income,
        date: DateTime.utc(2026, 12, 8),
        createdAt: createdAt,
        createdBy: 'uid-owner',
        updatedAt: createdAt,
      );
      final repository = InMemoryWalletRepository(
        latency: Duration.zero,
        movements: [original],
      );
      addTearDown(repository.dispose);
      final active = StreamIterator(repository.watchSummary());
      final trash = StreamIterator(repository.watchTrash());
      addTearDown(active.cancel);
      addTearDown(trash.cancel);
      expect(await active.moveNext(), isTrue);
      expect(active.current.balance, 20);
      expect(await trash.moveNext(), isTrue);
      expect(trash.current, isEmpty);

      await repository.softDelete(original.id);
      expect(await active.moveNext(), isTrue);
      expect(active.current.balance, 0);
      expect(active.current.movements, isEmpty);
      expect(await trash.moveNext(), isTrue);
      expect(trash.current.single.id, original.id);
      expect(trash.current.single.deletedAt, isNotNull);
      expect((await repository.loadTrash()).single.createdAt, createdAt);

      await repository.restoreMovement(original.id);
      expect(await active.moveNext(), isTrue);
      expect(active.current.balance, 20);
      expect(active.current.movements.single.id, original.id);
      expect(await trash.moveNext(), isTrue);
      expect(trash.current, isEmpty);
      final restored = active.current.movements.single;
      expect(restored.createdAt, createdAt);
      expect(restored.createdBy, 'uid-owner');
      expect(restored.title, original.title);
      expect(restored.category, original.category);
      expect(restored.date, original.date);
      expect(restored.updatedAt!.isAfter(createdAt), isTrue);
    },
  );
}
