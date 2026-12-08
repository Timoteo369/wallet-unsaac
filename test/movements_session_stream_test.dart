import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:wallet_unsaac/features/wallet/domain/entities/movement.dart';
import 'package:wallet_unsaac/features/wallet/domain/entities/wallet_summary.dart';
import 'package:wallet_unsaac/features/wallet/domain/repositories/wallet_repository.dart';
import 'package:wallet_unsaac/features/wallet/presentation/blocs/movements/movements_bloc.dart';
import 'package:wallet_unsaac/features/wallet/presentation/blocs/movements/movements_event.dart';
import 'package:wallet_unsaac/features/wallet/presentation/blocs/movements/movements_state.dart';

class _SessionRepository implements WalletRepository {
  WalletSummary current = const WalletSummary(movements: []);
  Completer<WalletSummary>? pendingAdd;

  @override
  Stream<WalletSummary> watchSummary() => Stream.value(current);
  @override
  Future<WalletSummary> loadSummary() async => current;
  @override
  Future<WalletSummary> addMovement(Movement movement) async =>
      pendingAdd == null ? current : await pendingAdd!.future;
  @override
  Future<WalletSummary> softDelete(String movementId) =>
      removeMovement(movementId);

  @override
  Future<WalletSummary> removeMovement(String movementId) async => current;
  @override
  Future<WalletSummary> updateMovement(Movement movement) async => current;
  @override
  Future<WalletSummary> clearMovements() async => current;

  @override
  Stream<WalletSummary> watchMonth(DateTime month) => watchSummary();
}

Future<void> _settle() =>
    Future<void>.delayed(const Duration(milliseconds: 20));

void main() {
  test('cambio de sesión limpia A y descarta snapshots tardíos', () async {
    final a = Movement(
      id: 'a',
      title: 'Movimiento A',
      category: 'Test',
      amount: 100,
      type: MovementType.income,
      date: DateTime(2026, 11, 1),
    );
    final b = Movement(
      id: 'b',
      title: 'Movimiento B',
      category: 'Test',
      amount: 25,
      type: MovementType.expense,
      date: DateTime(2026, 11, 2),
    );
    final repository = _SessionRepository()
      ..current = WalletSummary(movements: [a]);
    final bloc = MovementsBloc(repository: repository);
    addTearDown(bloc.close);

    bloc.add(const MovementsSessionChanged('uid-a'));
    await _settle();
    expect((bloc.state as MovementsReady).summary.movements.single.id, 'a');

    bloc.add(const MovementsSessionChanged(null));
    await _settle();
    expect(bloc.state, const MovementsInitial());

    bloc.add(MovementsSummaryArrived(1, WalletSummary(movements: [a])));
    await _settle();
    expect(bloc.state, const MovementsInitial());

    repository.current = WalletSummary(movements: [b]);
    bloc.add(const MovementsSessionChanged('uid-b'));
    await _settle();
    expect((bloc.state as MovementsReady).summary.movements.single.id, 'b');

    bloc.add(MovementsSummaryArrived(1, WalletSummary(movements: [a])));
    await _settle();
    expect((bloc.state as MovementsReady).summary.movements.single.id, 'b');
  });
  test(
    'respuesta de escritura de A no restaura datos después de salir',
    () async {
      final a = Movement(
        id: 'a',
        title: 'Movimiento A',
        category: 'Test',
        amount: 100,
        type: MovementType.income,
        date: DateTime(2026, 11, 1),
      );
      final repository = _SessionRepository()
        ..current = WalletSummary(movements: [a])
        ..pendingAdd = Completer<WalletSummary>();
      final bloc = MovementsBloc(repository: repository);
      addTearDown(bloc.close);

      bloc.add(const MovementsSessionChanged('uid-a'));
      await _settle();
      expect(bloc.state, isA<MovementsReady>());
      bloc.add(MovementAdded(a));
      await _settle();
      bloc.add(const MovementsSessionChanged(null));
      await _settle();
      expect(bloc.state, const MovementsInitial());
      repository.pendingAdd!.complete(WalletSummary(movements: [a]));
      await _settle();
      expect(bloc.state, const MovementsInitial());
    },
  );
}
