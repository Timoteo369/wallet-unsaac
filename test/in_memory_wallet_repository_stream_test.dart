import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:wallet_unsaac/features/wallet/data/repositories/in_memory_wallet_repository.dart';
import 'package:wallet_unsaac/features/wallet/domain/entities/movement.dart';

void main() {
  test('watchSummary emite el estado inicial y cada cambio', () async {
    final repository = InMemoryWalletRepository(
      latency: Duration.zero,
      movements: const [],
    );
    final iterator = StreamIterator(repository.watchSummary());
    expect(await iterator.moveNext(), isTrue);
    expect(iterator.current.movements, isEmpty);

    await repository.addMovement(
      Movement(
        id: 'tx-test',
        title: 'Prueba',
        category: 'Test',
        amount: 10,
        type: MovementType.expense,
        date: DateTime(2026, 11, 23),
      ),
    );
    expect(await iterator.moveNext(), isTrue);
    expect(iterator.current.movements.single.id, 'tx-test');
    expect(iterator.current.balance, -10);
    await iterator.cancel();
    await repository.dispose();
  });
}
