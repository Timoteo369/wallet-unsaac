import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:wallet_unsaac/features/wallet/domain/entities/movement.dart';
import 'package:wallet_unsaac/features/wallet/domain/entities/wallet_summary.dart';
import 'package:wallet_unsaac/features/wallet/domain/repositories/wallet_repository.dart';
import 'package:wallet_unsaac/features/wallet/presentation/blocs/movements/movements_bloc.dart';
import 'package:wallet_unsaac/features/wallet/presentation/blocs/movements/movements_event.dart';
import 'package:wallet_unsaac/features/wallet/presentation/blocs/movements/movements_state.dart';

class _DeferredRepository implements WalletRepository {
  _DeferredRepository(this.current);
  WalletSummary current;
  final writes = <Completer<WalletSummary>>[];

  @override
  Future<WalletSummary> loadSummary() async => current;
  @override
  Stream<WalletSummary> watchSummary() => Stream.value(current);
  @override
  Stream<WalletSummary> watchMonth(DateTime month) => watchSummary();
  @override
  Future<WalletSummary> updateMovement(Movement movement) {
    final pending = Completer<WalletSummary>();
    writes.add(pending);
    return pending.future;
  }

  @override
  Future<WalletSummary> addMovement(Movement movement) =>
      throw UnimplementedError();
  @override
  Future<WalletSummary> removeMovement(String id) => throw UnimplementedError();
  @override
  Future<WalletSummary> softDelete(String id) => throw UnimplementedError();
  @override
  Future<WalletSummary> clearMovements() => throw UnimplementedError();
}

void main() {
  Future<void> waitForWrite(
    _DeferredRepository repository, [
    int count = 1,
  ]) async {
    for (
      var attempt = 0;
      attempt < 10 && repository.writes.length < count;
      attempt++
    ) {
      await Future<void>.delayed(Duration.zero);
    }
    expect(repository.writes, hasLength(count));
  }

  final original = Movement(
    id: 'tx-a',
    title: 'Original',
    category: 'Trabajo',
    amount: 10,
    type: MovementType.income,
    date: DateTime(2026, 12, 8),
  );
  WalletSummary summary(Movement movement) =>
      WalletSummary(movements: [movement]);

  test(
    'muestra edición inmediata y confirma sin duplicar movimiento',
    () async {
      final repository = _DeferredRepository(summary(original));
      final bloc = MovementsBloc(repository: repository)
        ..add(const MovementsStarted());
      await bloc.stream.firstWhere((state) => state is MovementsReady);
      final edited = original.copyWith(title: 'Editado', amount: 20);
      final optimistic = bloc.stream.firstWhere(
        (state) => state is MovementsReady && state.isSyncing,
      );
      bloc.add(MovementUpdated(edited));
      final pending = await optimistic as MovementsReady;
      expect(pending.summary.balance, 20);
      expect(pending.summary.movements, hasLength(1));
      await waitForWrite(repository);
      final completed = bloc.stream.firstWhere(
        (state) =>
            state is MovementsReady &&
            !state.isSyncing &&
            state.summary.balance == 20,
      );
      repository.writes.single.complete(summary(edited));
      final ready = await completed as MovementsReady;
      expect(ready.summary.movements.single.id, original.id);
      await bloc.close();
    },
  );

  test('rechazo revierte saldo y conserva el resumen confirmado', () async {
    final repository = _DeferredRepository(summary(original));
    final bloc = MovementsBloc(repository: repository)
      ..add(const MovementsStarted());
    await bloc.stream.firstWhere((state) => state is MovementsReady);
    final optimistic = bloc.stream.firstWhere(
      (state) => state is MovementsReady && state.isSyncing,
    );
    bloc.add(MovementUpdated(original.copyWith(amount: 99)));
    expect((await optimistic as MovementsReady).summary.balance, 99);
    final failed = bloc.stream.firstWhere((state) => state is MovementsFailure);
    await waitForWrite(repository);
    repository.writes.single.completeError(Exception('denegado'));
    final failure = await failed as MovementsFailure;
    expect(failure.summary!.balance, 10);
    expect(failure.message, MovementsBloc.updateFailureMessage);
    await bloc.close();
  });

  test('fallo anterior no borra una edición posterior pendiente', () async {
    final repository = _DeferredRepository(summary(original));
    final bloc = MovementsBloc(repository: repository)
      ..add(const MovementsStarted());
    await bloc.stream.firstWhere((s) => s is MovementsReady);
    final first = original.copyWith(amount: 20);
    final second = original.copyWith(amount: 30);
    final firstPending = bloc.stream.firstWhere(
      (s) => s is MovementsReady && s.isSyncing && s.summary.balance == 20,
    );
    bloc.add(MovementUpdated(first));
    await firstPending;
    await waitForWrite(repository);
    final secondPending = bloc.stream.firstWhere(
      (s) => s is MovementsReady && s.isSyncing && s.summary.balance == 30,
    );
    bloc.add(MovementUpdated(second));
    await secondPending;
    final rejected = bloc.stream.firstWhere((s) => s is MovementsFailure);
    repository.writes[0].completeError(Exception('primera edición rechazada'));
    final failure = await rejected as MovementsFailure;
    expect(failure.summary!.balance, 30);
    expect(failure.isSyncing, isTrue);
    await waitForWrite(repository, 2);
    final confirmed = bloc.stream.firstWhere(
      (s) => s is MovementsReady && !s.isSyncing && s.summary.balance == 30,
    );
    repository.writes[1].complete(summary(second));
    expect((await confirmed as MovementsReady).summary.movements, hasLength(1));
    await bloc.close();
  });

  test('respuesta antigua no restaura datos de otra sesión', () async {
    final repository = _DeferredRepository(summary(original));
    final bloc = MovementsBloc(repository: repository);
    final readyA = bloc.stream.firstWhere((s) => s is MovementsReady);
    bloc.add(const MovementsSessionChanged('A'));
    await readyA;
    final pending = bloc.stream.firstWhere(
      (s) => s is MovementsReady && s.isSyncing,
    );
    bloc.add(MovementUpdated(original.copyWith(amount: 99)));
    await pending;
    await waitForWrite(repository);
    repository.current = summary(
      original.copyWith(title: 'Usuario B', amount: 7),
    );
    final readyB = bloc.stream.firstWhere(
      (s) => s is MovementsReady && s.summary.balance == 7,
    );
    bloc.add(const MovementsSessionChanged('B'));
    await readyB;
    repository.writes.single.complete(summary(original.copyWith(amount: 99)));
    await Future<void>.delayed(Duration.zero);
    expect((bloc.state as MovementsReady).summary.balance, 7);
    await bloc.close();
  });

  test(
    'snapshot local pendiente no se toma como confirmación del servidor',
    () async {
      final repository = _DeferredRepository(summary(original));
      final bloc = MovementsBloc(repository: repository);
      final ready = bloc.stream.firstWhere((s) => s is MovementsReady);
      bloc.add(const MovementsSessionChanged('A'));
      await ready;
      final optimistic = bloc.stream.firstWhere(
        (s) => s is MovementsReady && s.isSyncing,
      );
      bloc.add(MovementUpdated(original.copyWith(amount: 99)));
      await optimistic;
      await waitForWrite(repository);
      bloc.add(
        MovementsSummaryArrived(1, summary(original.copyWith(amount: 99))),
      );
      await Future<void>.delayed(Duration.zero);
      final rollback = bloc.stream.firstWhere((s) => s is MovementsFailure);
      repository.writes.single.completeError(Exception('rechazo remoto'));
      expect((await rollback as MovementsFailure).summary!.balance, 10);
      await bloc.close();
    },
  );
}
